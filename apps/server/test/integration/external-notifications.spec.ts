import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { ExternalNotificationsService } from '../../src/modules/external-notifications/external-notifications.service.js';
import type { MessageProvider, OutboundMessage } from '../../src/modules/external-notifications/message-provider.js';
import { addDays, localTime } from '../../src/modules/notifications/local-time.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

/** Phase 2, module 5 (specs/003-phase-2): WhatsApp notifications outside the app, FR-053. */
class FakeProvider implements MessageProvider {
  sent: OutboundMessage[] = [];
  failWith: string | null = null;
  async send(m: OutboundMessage) {
    if (this.failWith) throw new Error(this.failWith);
    this.sent.push(m);
  }
}

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let adminA: { id: string; token: string };
let adminB: { id: string; token: string };
let teacher: { id: string; token: string };
let consenting: { id: string; token: string; phone: string };
let silent: { id: string; token: string; phone: string };
let S1: string;
let S2: string;
let H1: string;
let svc: ExternalNotificationsService;
const fake = new FakeProvider();

const today = localTime(new Date(), 'Africa/Tripoli').date;
const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': '1.2.0' });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token, phone: u.phone };
}
const absent = (student: string, ago = 0) => ({
  entity: 'attendance', schema_version: 1,
  data: { id: uuidv7(), student_id: student, halaqa_id: H1, session_date: addDays(today, -ago), session_slot: 1, status: 'absent', recorded_at: new Date().toISOString() },
});
const push = (events: object[]) => http().post('/sync/push').set(as(teacher.token, A)).send({ device_id: 'dev-1', app_version: '1.2.0', events }).expect(201);
const rows = async () => (await admin.query(`SELECT * FROM outbound_messages WHERE school_id = $1 ORDER BY created_at, id`, [A])).rows;
const consent = (token: string, granted: boolean, channel = 'whatsapp') => http().put(`/guardian/channel-consents/${channel}`).set(as(token, A)).send({ granted });

describe('external notifications (FR-053)', () => {
  beforeAll(async () => {
    app = await createApp();
    svc = app.get(ExternalNotificationsService);
    svc.useProvider(fake);
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    for (const f of ['external_notifications', 'guardian_portal']) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,$2,true)`, [A, f]);
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    teacher = await member(A, 'teacher');
    consenting = await member(A, 'guardian');
    silent = await member(A, 'guardian');
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA.token, A)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: teacher.id });
    S1 = (await post('/students', { full_name: 'Ali Student', gender: 'm' })).id;
    S2 = (await post('/students', { full_name: 'Omar Other', gender: 'm' })).id;
    for (const s of [S1, S2]) await post(`/halaqat/${H1}/enrollments`, { student_id: s });
    for (const [g, s] of [[consenting.id, S1], [silent.id, S1], [consenting.id, S2]]) {
      await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3)`, [g, s, A]);
    }
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM outbound_messages WHERE school_id = ANY($1)`, [schools]);
    await admin.query(`DELETE FROM guardian_channel_consents WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'external_notifications'`, [A]);
    await consent(consenting.token, true).expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'external_notifications'`, [A]);
  });

  it('records explicit consent per guardian and channel, with its time (FR-053a)', async () => {
    await consent(consenting.token, true, 'telegram').expect(422);
    await consent(consenting.token, true).expect(200).expect((r) => expect(r.body).toMatchObject({ channel: 'whatsapp', granted: true }));
    const stored = (await admin.query(`SELECT granted_at, revoked_at FROM guardian_channel_consents WHERE guardian_user_id = $1`, [consenting.id])).rows[0];
    expect(stored.granted_at).not.toBeNull();
    expect(stored.revoked_at).toBeNull();
    await http().get('/guardian/channel-consents').set(as(consenting.token, A)).expect(200).expect((r) => expect(r.body.items).toEqual([{ channel: 'whatsapp', granted: true, granted_at: expect.any(String) }]));
    await consent(adminA.token, true).expect(403);
  });

  it('sends an absence message only to a guardian who agreed, with their own child\'s details only (scenario 1)', async () => {
    await push([absent(S1)]);
    await svc.dispatch(A);
    expect(fake.sent).toHaveLength(1);
    expect(fake.sent[0]).toMatchObject({ to: consenting.phone, template: 'absence', channel: 'whatsapp' });
    expect(fake.sent[0]!.params).toEqual({ student_name: 'Ali Student', date: today });
    expect(JSON.stringify(fake.sent)).not.toContain('Omar');
  });

  it('never repeats a message, however many times the same absence arrives (scenario 2)', async () => {
    await push([absent(S1)]); // the same day again, as a new event
    await svc.dispatch(A);
    await svc.dispatch(A);
    expect(fake.sent).toHaveLength(1);
    expect((await rows()).filter((r) => r.status === 'sent')).toHaveLength(1);
  });

  it('retries a failure a few times, then shows it to the admin (scenario 2)', async () => {
    fake.failWith = 'provider down';
    await push([absent(S2)]);
    await svc.dispatch(A);
    await svc.dispatch(A);
    let r = (await rows()).find((x) => x.student_id === S2)!;
    expect(r).toMatchObject({ status: 'queued', attempts: 2, last_error: 'provider down' });
    await svc.dispatch(A);
    r = (await rows()).find((x) => x.student_id === S2)!;
    expect(r).toMatchObject({ status: 'failed', attempts: 3 });
    await svc.dispatch(A); // a failed message is not tried again
    expect((await rows()).find((x) => x.student_id === S2)!.attempts).toBe(3);
    const st = (await http().get('/external-notifications/status').set(as(adminA.token, A)).expect(200)).body;
    expect(st).toMatchObject({ failed: 1, cap: 500 });
    await http().get('/external-notifications/status').set(as(teacher.token, A)).expect(403);
    fake.failWith = null;
  });

  it('stops after a guardian turns the channel off, and the app notice remains (scenario 3)', async () => {
    await consent(consenting.token, false).expect(200).expect((r) => expect(r.body.granted).toBe(false));
    const before = fake.sent.length;
    await push([absent(S1, 1)]);
    await svc.dispatch(A);
    expect(fake.sent).toHaveLength(before);
    const inApp = await admin.query(`SELECT count(*)::int AS n FROM notifications WHERE school_id = $1 AND user_id = $2 AND kind = 'absence'`, [A, consenting.id]);
    expect(inApp.rows[0].n).toBeGreaterThan(0);
    await consent(consenting.token, true).expect(200);
  });

  it('never sends a guardian\'s message through someone who did not agree', async () => {
    expect(fake.sent.every((m) => m.to !== silent.phone)).toBe(true);
  });

  it('stops at the school\'s monthly cap and tells the admin (scenario 4, FR-053c)', async () => {
    await admin.query(`UPDATE schools SET external_monthly_cap = 1 WHERE id = $1`, [A]);
    const before = fake.sent.length;
    await push([absent(S1, 2)]);
    await svc.dispatch(A);
    expect(fake.sent).toHaveLength(before);
    expect((await rows()).filter((r) => r.status === 'capped')).toHaveLength(1);
    const st = (await http().get('/external-notifications/status').set(as(adminA.token, A)).expect(200)).body;
    expect(st).toMatchObject({ cap: 1, capped: 1 });
    expect(st.sent_this_month).toBeGreaterThanOrEqual(1);
  });

  it('shows the platform admin each school\'s usage', async () => {
    const pa = await seedUser(admin, { platformAdmin: true });
    users.push(pa.id);
    const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: pa.phone, password: PASSWORD }).expect(201)).body.access_token as string;
    const usage = (await http().get('/platform/external-usage').set({ Authorization: `Bearer ${token}`, 'X-App-Version': '1.2.0' }).expect(200)).body.items;
    expect(usage.find((u: { school_id: string }) => u.school_id === A)).toMatchObject({ cap: 1, sent_this_month: expect.any(Number) });
    await http().get('/platform/external-usage').set(as(adminA.token, A)).expect(403);
  });

  it('keeps schools apart', async () => {
    await http().get('/external-notifications/status').set(as(adminB.token, B)).expect(403); // feature is off in B
    await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'external_notifications',true)`, [B]);
    expect((await http().get('/external-notifications/status').set(as(adminB.token, B)).expect(200)).body).toMatchObject({ sent_this_month: 0, failed: 0 });
  });
});
