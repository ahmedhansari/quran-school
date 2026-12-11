import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { seedMushaf } from '../../src/modules/mushaf/seed.js';

process.env.MIN_SUPPORTED_APP_VERSION = '1.0.0';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A = '', B = '';
let edition = '';
let adminA = '', teacher1 = '', teacher2 = '', guardianA = '', supervisorA = '', adminB = '';
let teacher1Membership = '';
let H1 = '', H2 = '', S1 = '', S2 = '', S1b = '';
let studentB = '', halaqaB = '';

const http = () => request(app.getHttpServer());
const as = (token: string, school: string, version = '1.2.0') => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school, 'X-App-Version': version });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}

const recitation = (over: Record<string, unknown> = {}) => ({
  entity: 'recitation',
  schema_version: 1,
  data: {
    id: uuidv7(), student_id: S1, halaqa_id: H1, type: 'new', mushaf_edition_id: edition,
    from_surah: 2, from_ayah: 1, to_surah: 2, to_ayah: 5, grade: 4, error_tags: ['tajweed'],
    recorded_at: new Date(Date.now() - 60_000).toISOString(), ...over,
  },
});
const attendance = (over: Record<string, unknown> = {}) => ({
  entity: 'attendance',
  schema_version: 1,
  data: { id: uuidv7(), student_id: S1, halaqa_id: H1, session_date: '2026-12-10', session_slot: 1, status: 'present', recorded_at: new Date(Date.now() - 60_000).toISOString(), ...over },
});
const push = (events: unknown[], token = teacher1, school = A, device = 'device-1', version = '1.2.0') =>
  http().post('/sync/push').set(as(token, school, version)).send({ device_id: device, app_version: version, events });
const stored = async (table: string, id: string) => (await admin.query(`SELECT * FROM ${table} WHERE id = $1`, [id])).rows;

describe('POST /sync/push (T210, T211)', () => {
  beforeAll(async () => {
    await seedMushaf(admin);
    app = await createApp();
    edition = (await admin.query(`SELECT id FROM mushaf_editions WHERE code = 'qalun-libya'`)).rows[0].id;
    for (const name of ['A', 'B']) {
      const s = await seedSchool(admin, name);
      await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [s.id, edition]);
      schools.push(s.id);
      if (name === 'A') A = s.id; else B = s.id;
    }
    adminA = (await member(A, 'school_admin')).token;
    adminB = (await member(B, 'school_admin')).token;
    const t1 = await member(A, 'teacher');
    teacher1 = t1.token;
    teacher2 = (await member(A, 'teacher')).token;
    guardianA = (await member(A, 'guardian')).token;
    supervisorA = (await member(A, 'supervisor')).token;
    const post = async (path: string, body: object, token = adminA, school = A) => (await http().post(path).set(as(token, school)).send(body).expect(201)).body;
    H1 = (await post('/halaqat', { name: 'H1' })).id;
    H2 = (await post('/halaqat', { name: 'H2' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: t1.id });
    const t2id = (await admin.query(`SELECT user_id FROM memberships WHERE school_id = $1 AND role = 'teacher' AND user_id <> $2`, [A, t1.id])).rows[0].user_id;
    await post(`/halaqat/${H2}/teachers`, { user_id: t2id });
    teacher1Membership = (await admin.query(`SELECT id FROM memberships WHERE school_id = $1 AND user_id = $2`, [A, t1.id])).rows[0].id;
    S1 = (await post('/students', { full_name: 'Student One', gender: 'm' })).id;
    S1b = (await post('/students', { full_name: 'Student OneB', gender: 'm' })).id;
    S2 = (await post('/students', { full_name: 'Student Two', gender: 'm' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1b });
    await post(`/halaqat/${H2}/enrollments`, { student_id: S2 });
    studentB = await seedStudent(admin, B, 'Other School Kid');
    halaqaB = (await post('/halaqat', { name: 'HB' }, adminB, B)).id;
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
    delete process.env.MIN_SUPPORTED_APP_VERSION;
  });

  it('accepts recitation and attendance events and stores them with server-side fields', async () => {
    const r = recitation();
    const a = attendance();
    const res = await push([r, a]).expect(201);
    expect(res.body.results).toEqual([
      { index: 0, id: r.data.id, status: 'accepted' },
      { index: 1, id: a.data.id, status: 'accepted' },
    ]);
    const [row] = await stored('recitation_events', r.data.id as string);
    expect(row).toMatchObject({ school_id: A, student_id: S1, halaqa_id: H1, type: 'new', grade: 4, device_id: 'device-1', app_version: '1.2.0', schema_version: 1 });
    expect(row.teacher_membership_id).toBe(teacher1Membership); // taken from the token, never from the device
    expect(row.error_tags).toEqual(['tajweed']);
    expect(row.received_at.getTime()).toBeGreaterThan(Date.now() - 60_000);
    const [att] = await stored('attendance_events', a.data.id as string);
    expect(att).toMatchObject({ school_id: A, status: 'present', session_slot: 1 });
  });

  it('a repeated push stores nothing twice and reports duplicates', async () => {
    const e = recitation();
    await push([e]).expect(201);
    const again = await push([e, recitation()]).expect(201);
    expect(again.body.results.map((x: { status: string }) => x.status)).toEqual(['duplicate', 'accepted']);
    expect(await stored('recitation_events', e.data.id as string)).toHaveLength(1);
  });

  it('two identical pushes at the same time still store each event once', async () => {
    const events = Array.from({ length: 20 }, () => recitation());
    const [x, y] = await Promise.all([push(events), push(events)]);
    expect(x.status).toBe(201);
    expect(y.status).toBe(201);
    const ids = events.map((e) => e.data.id);
    const n = await admin.query(`SELECT count(*)::int AS n FROM recitation_events WHERE id = ANY($1)`, [ids]);
    expect(n.rows[0].n).toBe(20);
    const all = [...x.body.results, ...y.body.results];
    expect(all.filter((r: { status: string }) => r.status === 'accepted')).toHaveLength(20);
    expect(all.filter((r: { status: string }) => r.status === 'duplicate')).toHaveLength(20);
  });

  it('a rejected event does not fail the others in the batch', async () => {
    const good1 = recitation();
    const bad = recitation({ grade: 6 });
    const good2 = attendance();
    const res = await push([good1, bad, good2]).expect(201);
    expect(res.body.results.map((x: { status: string }) => x.status)).toEqual(['accepted', 'rejected', 'accepted']);
    expect(res.body.results[1]).toMatchObject({ index: 1, id: bad.data.id, error: 'INVALID_FIELD', field: 'grade' });
    expect(await stored('recitation_events', bad.data.id as string)).toHaveLength(0);
    expect(await stored('recitation_events', good1.data.id as string)).toHaveLength(1);
    expect(await stored('attendance_events', good2.data.id as string)).toHaveLength(1);
  });

  it('validates every field of a recitation', async () => {
    const cases: [Record<string, unknown>, string, string?][] = [
      [{ grade: 0 }, 'INVALID_FIELD', 'grade'],
      [{ grade: 2.5 }, 'INVALID_FIELD', 'grade'],
      [{ type: 'bogus' }, 'INVALID_FIELD', 'type'],
      [{ error_tags: ['hifz', 'nope'] }, 'INVALID_FIELD', 'error_tags'],
      [{ note: 'x'.repeat(501) }, 'INVALID_FIELD', 'note'],
      [{ student_id: 'not-a-uuid' }, 'INVALID_FIELD', 'student_id'],
      [{ recorded_at: 'yesterday' }, 'INVALID_FIELD', 'recorded_at'],
      [{ session_slot: 3 }, 'INVALID_FIELD', 'session_slot'],
      [{ to_surah: 2, to_ayah: 287 }, 'INVALID_RANGE'],
      [{ from_surah: 115 }, 'INVALID_RANGE'],
      [{ from_surah: 2, from_ayah: 10, to_surah: 2, to_ayah: 5 }, 'INVALID_RANGE'],
      [{ from_surah: 0 }, 'INVALID_RANGE'],
      [{ id: randomUUID() }, 'INVALID_ID'], // a v4 id: the device must generate v7
      [{ id: 'nope' }, 'INVALID_ID'],
      [{ mushaf_edition_id: randomUUID() }, 'EDITION_MISMATCH'],
    ];
    const res = await push(cases.map(([over]) => recitation(over))).expect(201);
    res.body.results.forEach((r: { status: string; error: string; field?: string }, i: number) => {
      const [, code, field] = cases[i];
      expect(r, JSON.stringify(cases[i][0])).toMatchObject({ status: 'rejected', error: code, ...(field ? { field } : {}) });
    });
  });

  it('validates attendance events', async () => {
    const cases: [Record<string, unknown>, string][] = [
      [{ status: 'sleeping' }, 'status'],
      [{ session_slot: 0 }, 'session_slot'],
      [{ session_slot: 3 }, 'session_slot'],
      [{ session_date: '2026-13-45' }, 'session_date'],
      [{ session_date: 'today' }, 'session_date'],
    ];
    const res = await push(cases.map(([o]) => attendance(o))).expect(201);
    res.body.results.forEach((r: { status: string; field: string }, i: number) => expect(r).toMatchObject({ status: 'rejected', field: cases[i][1] }));
  });

  it('rejects unknown entities and unsupported schema versions per event', async () => {
    const res = await push([{ entity: 'payment', schema_version: 1, data: { id: uuidv7() } }, { ...recitation(), schema_version: 99 }, { entity: 'recitation' }, 'garbage']).expect(201);
    expect(res.body.results.map((r: { error: string }) => r.error)).toEqual(['UNKNOWN_ENTITY', 'UNSUPPORTED_SCHEMA', 'INVALID_FIELD', 'INVALID_FIELD']);
  });

  it('a teacher can only push for halaqat they teach; the admin can push for any', async () => {
    const other = recitation({ student_id: S2, halaqa_id: H2 });
    const r1 = await push([other], teacher1).expect(201);
    expect(r1.body.results[0]).toMatchObject({ status: 'rejected', error: 'NOT_YOUR_HALAQA' });
    const r2 = await push([recitation({ student_id: S2, halaqa_id: H2 })], adminA).expect(201);
    expect(r2.body.results[0].status).toBe('accepted');
    const r3 = await push([recitation({ student_id: S2, halaqa_id: H2 })], teacher2).expect(201);
    expect(r3.body.results[0].status).toBe('accepted');
  });

  it("rejects a student who was never in that halaqa, and other schools' students and halaqat", async () => {
    const res = await push([
      recitation({ student_id: S2, halaqa_id: H1 }),
      recitation({ student_id: studentB }),
      recitation({ halaqa_id: halaqaB }),
      recitation({ student_id: randomUUID() }),
    ]).expect(201);
    expect(res.body.results.map((r: { error: string }) => r.error)).toEqual(['STUDENT_NOT_IN_HALAQA', 'UNKNOWN_STUDENT', 'UNKNOWN_HALAQA', 'UNKNOWN_STUDENT']);
  });

  it('still accepts an offline event for a student who has since moved to another halaqa', async () => {
    const moved = await admin.query(`SELECT id FROM enrollments WHERE school_id = $1 AND student_id = $2 AND halaqa_id = $3`, [A, S1b, H1]);
    await http().post(`/enrollments/${moved.rows[0].id}/end`).set(as(adminA, A)).expect(201);
    const res = await push([recitation({ student_id: S1b })]).expect(201);
    expect(res.body.results[0].status).toBe('accepted');
  });

  it('corrections must point at an existing event of the same student', async () => {
    const original = recitation();
    const other = recitation({ student_id: S1b });
    await push([original, other]).expect(201);
    const res = await push([
      recitation({ type: 'correction', corrects_event_id: original.data.id, grade: 3 }),
      recitation({ type: 'correction', corrects_event_id: randomUUID() }),
      recitation({ type: 'correction', corrects_event_id: other.data.id }),
      recitation({ type: 'correction' }),
      recitation({ type: 'new', corrects_event_id: original.data.id }),
    ]).expect(201);
    expect(res.body.results.map((r: { status: string; error?: string }) => r.error ?? r.status)).toEqual([
      'accepted', 'CORRECTION_TARGET_INVALID', 'CORRECTION_TARGET_INVALID', 'INVALID_FIELD', 'INVALID_FIELD',
    ]);
  });

  it('a correction may follow its original inside the same batch', async () => {
    const original = recitation();
    const fix = recitation({ type: 'correction', corrects_event_id: original.data.id });
    const res = await push([original, fix]).expect(201);
    expect(res.body.results.map((r: { status: string }) => r.status)).toEqual(['accepted', 'accepted']);
  });

  it("a device clock in the future is corrected to the server's time, and the event is kept", async () => {
    const e = recitation({ recorded_at: new Date(Date.now() + 3 * 86_400_000).toISOString() });
    const res = await push([e]).expect(201);
    expect(res.body.results[0]).toMatchObject({ status: 'accepted', warning: 'CLOCK_ADJUSTED' });
    const [row] = await stored('recitation_events', e.data.id as string);
    expect(row.recorded_at.getTime()).toBeLessThanOrEqual(row.received_at.getTime() + 1000);
    const slight = recitation({ recorded_at: new Date(Date.now() + 60_000).toISOString() }); // within the 5 minute tolerance
    const ok = await push([slight]).expect(201);
    expect(ok.body.results[0].warning).toBeUndefined();
  });

  it('the first accepted recitation locks the riwayah; attendance alone does not', async () => {
    const s = await seedSchool(admin, 'lock');
    schools.push(s.id);
    await admin.query(`UPDATE schools SET mushaf_edition_id = $2 WHERE id = $1`, [s.id, edition]);
    const t = await seedUser(admin);
    users.push(t.id);
    await seedMembership(admin, t.id, s.id, 'school_admin');
    const token = (await http().post('/auth/login').set('X-App-Version', '1.2.0').send({ phone: t.phone, password: PASSWORD }).expect(201)).body.access_token as string;
    const post = async (path: string, body: object) => (await http().post(path).set(as(token, s.id)).send(body).expect(201)).body;
    const h = (await post('/halaqat', { name: 'Lock' })).id;
    const st = (await post('/students', { full_name: 'Lock Kid', gender: 'm' })).id;
    await post(`/halaqat/${h}/enrollments`, { student_id: st });
    const locked = async () => (await admin.query(`SELECT riwayah_locked_at FROM schools WHERE id = $1`, [s.id])).rows[0].riwayah_locked_at;
    await push([attendance({ student_id: st, halaqa_id: h })], token, s.id).expect(201);
    expect(await locked()).toBeNull();
    await push([recitation({ student_id: st, halaqa_id: h })], token, s.id).expect(201);
    expect(await locked()).not.toBeNull();
  });

  it('an event id already used by another school is rejected, never reported as a duplicate', async () => {
    const e = recitation();
    await push([e], teacher1, A).expect(201);
    const sbTeacher = await member(B, 'school_admin');
    const hb = halaqaB;
    await http().post(`/halaqat/${hb}/enrollments`).set(as(adminB, B)).send({ student_id: studentB }).expect(201);
    const clash = recitation({ id: e.data.id, student_id: studentB, halaqa_id: hb });
    const res = await push([clash], sbTeacher.token, B).expect(201);
    expect(res.body.results[0]).toMatchObject({ status: 'rejected', error: 'ID_CONFLICT' });
    expect((await stored('recitation_events', e.data.id as string))[0].school_id).toBe(A);
  });

  it('refuses a batch larger than 500 events and accepts exactly 500', async () => {
    await push(Array.from({ length: 501 }, () => attendance())).expect(422);
    await push([]).expect(422);
    const res = await push(Array.from({ length: 500 }, () => recitation())).expect(201);
    expect(res.body.results).toHaveLength(500);
    expect(res.body.results.every((r: { status: string }) => r.status === 'accepted')).toBe(true);
  });

  it('validates the envelope', async () => {
    await http().post('/sync/push').set(as(teacher1, A)).send({ app_version: '1.2.0', events: [recitation()] }).expect(422);
    await http().post('/sync/push').set(as(teacher1, A)).send({ device_id: 'd', app_version: '1.2.0', events: 'nope' }).expect(422);
    await http().post('/sync/push').set(as(teacher1, A)).send({ device_id: 'd', app_version: 'abc', events: [recitation()] }).expect(422);
  });

  it('an app older than the minimum gets 426 and nothing is stored', async () => {
    const e = recitation();
    await push([e], teacher1, A, 'device-1', '0.9.0').expect(426);
    expect(await stored('recitation_events', e.data.id as string)).toHaveLength(0);
  });

  it('only teachers and the school admin push; everyone needs a token and membership', async () => {
    await push([recitation()], guardianA).expect(403);
    await push([recitation()], supervisorA).expect(403);
    await http().post('/sync/push').set({ 'X-School-Id': A, 'X-App-Version': '1.2.0' }).send({ device_id: 'd', app_version: '1.2.0', events: [recitation()] }).expect(401);
    await push([recitation()], teacher1, B).expect(404);
  });

  it('records the device and its app version for the school', async () => {
    await push([recitation()], teacher1, A, 'cursor-device', '1.3.0');
    const { rows } = await admin.query(`SELECT last_seen_app_version FROM sync_cursors WHERE device_id = 'cursor-device' AND school_id = $1`, [A]);
    expect(rows).toEqual([{ last_seen_app_version: '1.3.0' }]);
  });
});
