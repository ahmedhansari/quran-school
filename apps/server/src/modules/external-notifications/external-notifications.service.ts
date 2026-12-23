import { Injectable, Logger, type OnModuleDestroy, type OnModuleInit } from '@nestjs/common';
import { Queue, Worker } from 'bullmq';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import { newRedis, queuePrefix } from '../../common/queue/redis.js';
import { type Channel, CHANNELS, type MessageProvider, UnconfiguredProvider } from './message-provider.js';
import { WhatsAppProvider } from './whatsapp-provider.js';

export const FEATURE = 'external_notifications';
export const MAX_ATTEMPTS = 3;
export type Queued = { user_id: string; student_id: string; kind: string; dedupe_key: string; data: unknown };

const monthStart = (now = new Date()) => new Date(Date.UTC(now.getUTCFullYear(), now.getUTCMonth(), 1));

@Injectable()
export class ExternalNotificationsService implements OnModuleInit, OnModuleDestroy {
  private readonly log = new Logger(ExternalNotificationsService.name);
  private provider: MessageProvider = WhatsAppProvider.fromEnv() ?? new UnconfiguredProvider();
  /** One run per school at a time inside this process, so a message is never handed to the provider twice. */
  private readonly running = new Map<string, Promise<void>>();
  private queue?: Queue;
  private worker?: Worker;

  constructor(private readonly prisma: PrismaService) {}

  useProvider(p: MessageProvider) {
    this.provider = p;
  }

  /** Every minute, where the app asks for it (EXTERNAL_DISPATCH_SCHEDULE=on). The teacher's sync never waits for a provider. */
  async onModuleInit() {
    if (process.env.EXTERNAL_DISPATCH_SCHEDULE !== 'on') return;
    const prefix = queuePrefix();
    this.queue = new Queue('external-dispatch', { connection: newRedis(), prefix });
    this.queue.on('error', (e) => this.log.error(`queue: ${e.message}`));
    this.worker = new Worker('external-dispatch', async () => this.dispatchAll(), { connection: newRedis(), prefix });
    this.worker.on('error', (e) => this.log.error(`worker: ${e.message}`));
    await this.queue.upsertJobScheduler('every-minute', { every: 60_000 }, { name: 'dispatch' });
  }
  async onModuleDestroy() {
    await this.worker?.close();
    await this.queue?.close();
  }

  async enabled(tx: Tx, schoolId: string) {
    return (await tx.featureFlag.findUnique({ where: { school_id_feature: { school_id: schoolId, feature: FEATURE } } }))?.enabled === true;
  }

  /** Queues a message for each guardian who agreed to a channel. Called with the in-app notices that were just created. */
  async enqueue(tx: Tx, schoolId: string, notices: Queued[]) {
    if (!notices.length || !(await this.enabled(tx, schoolId))) return;
    const consents = await tx.guardianChannelConsent.findMany({ where: { guardian_user_id: { in: [...new Set(notices.map((n) => n.user_id))] }, revoked_at: null } });
    const data = notices
      .filter((n) => n.kind === 'absence')
      .flatMap((n) => {
        const d = n.data as { student_name?: string; date?: string };
        return consents
          .filter((c) => c.guardian_user_id === n.user_id)
          .map((c) => ({
            school_id: schoolId, guardian_user_id: n.user_id, student_id: n.student_id, channel: c.channel, template: 'absence',
            // Only this guardian's own child: the template carries nothing about anyone else.
            params: { student_name: d.student_name ?? '', date: d.date ?? '' }, dedupe_key: `${c.channel}:${n.dedupe_key}:${n.user_id}`,
          }));
      });
    if (data.length) await tx.outboundMessage.createMany({ data, skipDuplicates: true });
  }

  async dispatchAll() {
    const schools = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    for (const { id } of schools) await this.dispatch(id).catch((e) => this.log.error(`dispatch ${id}: ${(e as Error).message}`));
  }

  /** Sends what is queued: respects consent withdrawn since, the monthly cap, and gives up after MAX_ATTEMPTS. */
  dispatch(schoolId: string): Promise<void> {
    const run = (this.running.get(schoolId) ?? Promise.resolve()).then(() => this.run(schoolId));
    const tail = run.catch(() => undefined);
    this.running.set(schoolId, tail);
    void tail.then(() => this.running.get(schoolId) === tail && this.running.delete(schoolId));
    return run;
  }

  private async run(schoolId: string) {
    const { queued, cap, sentSoFar } = await this.prisma.withSchool(schoolId, async (tx) => {
      const school = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { external_monthly_cap: true } });
      return {
        cap: school.external_monthly_cap,
        sentSoFar: await tx.outboundMessage.count({ where: { status: 'sent', sent_at: { gte: monthStart() } } }),
        queued: await tx.outboundMessage.findMany({ where: { status: 'queued' }, orderBy: [{ created_at: 'asc' }, { id: 'asc' }], take: 200 }),
      };
    });
    let sent = sentSoFar;
    for (const m of queued) {
      if (sent >= cap) {
        await this.prisma.withSchool(schoolId, (tx) => tx.outboundMessage.update({ where: { id: m.id }, data: { status: 'capped' } }));
        continue;
      }
      const target = await this.prisma.withSchool(schoolId, async (tx) => {
        const consent = await tx.guardianChannelConsent.findUnique({ where: { guardian_user_id_school_id_channel: { guardian_user_id: m.guardian_user_id, school_id: schoolId, channel: m.channel } } });
        if (!consent || consent.revoked_at) return null; // withdrawn after queueing
        return tx.user.findUnique({ where: { id: m.guardian_user_id }, select: { phone: true } });
      });
      if (!target) {
        await this.prisma.withSchool(schoolId, (tx) => tx.outboundMessage.update({ where: { id: m.id }, data: { status: 'failed', last_error: 'NO_CONSENT' } }));
        continue;
      }
      try {
        await this.provider.send({ to: target.phone, channel: m.channel as Channel, template: m.template, params: m.params as Record<string, string> });
        sent++;
        await this.prisma.withSchool(schoolId, (tx) => tx.outboundMessage.update({ where: { id: m.id }, data: { status: 'sent', attempts: { increment: 1 }, sent_at: new Date(), last_error: null } }));
      } catch (e) {
        const attempts = m.attempts + 1;
        await this.prisma.withSchool(schoolId, (tx) =>
          tx.outboundMessage.update({ where: { id: m.id }, data: { attempts, last_error: (e as Error).message.slice(0, 200), status: attempts >= MAX_ATTEMPTS ? 'failed' : 'queued' } }),
        );
      }
    }
  }

  setConsent(schoolId: string, userId: string, channel: string, granted: boolean) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const now = new Date();
      const where = { guardian_user_id_school_id_channel: { guardian_user_id: userId, school_id: schoolId, channel } };
      if (granted) {
        await tx.guardianChannelConsent.upsert({
          where, create: { guardian_user_id: userId, school_id: schoolId, channel, granted_at: now }, update: { granted_at: now, revoked_at: null },
        });
      } else {
        await tx.guardianChannelConsent.updateMany({ where: { guardian_user_id: userId, channel, revoked_at: null }, data: { revoked_at: now } });
      }
      return { channel, granted };
    });
  }

  consents(schoolId: string, userId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => ({
      items: (await tx.guardianChannelConsent.findMany({ where: { guardian_user_id: userId, revoked_at: null } })).map((c) => ({ channel: c.channel, granted: true, granted_at: c.granted_at })),
    }));
  }

  /** What the admin sees: this month's use against the cap, and what failed or was held back. */
  status(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const since = monthStart();
      const { external_monthly_cap: cap } = await tx.school.findUniqueOrThrow({ where: { id: schoolId }, select: { external_monthly_cap: true } });
      const [sent, failed, capped, queued] = await Promise.all([
        tx.outboundMessage.count({ where: { status: 'sent', sent_at: { gte: since } } }),
        tx.outboundMessage.count({ where: { status: 'failed', created_at: { gte: since } } }),
        tx.outboundMessage.count({ where: { status: 'capped', created_at: { gte: since } } }),
        tx.outboundMessage.count({ where: { status: 'queued' } }),
      ]);
      return { sent_this_month: sent, cap, failed, capped, queued };
    });
  }

  /** For the platform admin: every school's use against its cap. */
  async usage() {
    const ids = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    const items = [];
    for (const { id } of ids) {
      const name = (await this.prisma.withSchool(id, (tx) => tx.school.findUniqueOrThrow({ where: { id }, select: { name: true } }))).name;
      const st = await this.status(id);
      items.push({ school_id: id, name, sent_this_month: st.sent_this_month, cap: st.cap, capped: st.capped });
    }
    return { items: items.sort((a, b) => a.name.localeCompare(b.name, 'ar') || a.school_id.localeCompare(b.school_id)) };
  }
}

export { CHANNELS };
