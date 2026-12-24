import { Injectable } from '@nestjs/common';
import type { Prisma } from '../../generated/prisma/client.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';
import { ExternalNotificationsService } from '../external-notifications/external-notifications.service.js';
import { PushSender } from './push-sender.js';

export type NewNotification = { user_id: string; student_id: string; kind: 'absence' | 'daily' | 'weekly'; dedupe_key: string; data: Record<string, unknown> };
export type Absence = { student_id: string; date: string; slot: number };
export const GUARDIAN_FEATURE = 'guardian_portal';

@Injectable()
export class NotificationsService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly push: PushSender,
    private readonly external: ExternalNotificationsService,
  ) {}

  async enabled(tx: Tx, schoolId: string) {
    const flag = await tx.featureFlag.findUnique({ where: { school_id_feature: { school_id: schoolId, feature: GUARDIAN_FEATURE } } });
    return flag?.enabled === true;
  }

  /** Writes what is new (the unique dedupe key drops repeats) and hands only that to the phone channel. */
  async deliver(tx: Tx, schoolId: string, rows: NewNotification[]) {
    if (!rows.length) return [];
    return tx.notification.createManyAndReturn({
      data: rows.map((r) => ({ ...r, school_id: schoolId, data: r.data as Prisma.InputJsonValue })),
      skipDuplicates: true,
      select: { user_id: true, student_id: true, kind: true, dedupe_key: true, data: true },
    });
  }

  /** FR-041: tells the guardians of students who stand as absent after a sync. */
  async absences(schoolId: string, absences: Absence[]) {
    if (!absences.length) return;
    const created = await this.prisma.withSchool(schoolId, async (tx) => {
      if (!(await this.enabled(tx, schoolId))) return [];
      const ids = [...new Set(absences.map((a) => a.student_id))];
      const links = await tx.guardianLink.findMany({ where: { student_id: { in: ids } } });
      const names = new Map((await tx.student.findMany({ where: { id: { in: ids } }, select: { id: true, full_name: true } })).map((s) => [s.id, s.full_name]));
      const rows: NewNotification[] = [];
      for (const a of absences) {
        // A later correction of the roll call wins: only tell what still stands.
        const [standing] = await tx.$queryRaw<{ status: string }[]>`
          SELECT status::text FROM attendance_current
           WHERE student_id = ${a.student_id}::uuid AND session_date = ${a.date}::date AND session_slot = ${a.slot}`;
        if (standing?.status !== 'absent') continue;
        for (const link of links.filter((l) => l.student_id === a.student_id)) {
          rows.push({
            user_id: link.guardian_user_id,
            student_id: a.student_id,
            kind: 'absence',
            dedupe_key: `absence:${a.student_id}:${a.date}:${a.slot}`,
            data: { student_name: names.get(a.student_id), date: a.date, slot: a.slot },
          });
        }
      }
      const delivered = await this.deliver(tx, schoolId, rows);
      // The same notice also goes out on the channels a guardian agreed to; a provider's speed never touches this request.
      await this.external.enqueue(tx, schoolId, delivered);
      return delivered;
    });
    // Not awaited: a slow phone service must not hold up the teacher's sync.
    void this.push.send(created.map((c) => ({ user_id: c.user_id, kind: c.kind, data: c.data as Record<string, unknown> })));
  }
}
