import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { uuidv7 } from '../helpers/uuid7.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedStudent, seedUser } from '../helpers/app.js';
import { NotesService } from '../../src/modules/notes/notes.service.js';

/** Phase 2, module 4 (specs/003-phase-2): the teacher's text and voice note, FR-033. */
const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let A: string;
let B: string;
let adminA: { id: string; token: string };
let adminB: { id: string; token: string };
let teacher: { id: string; token: string };
let otherTeacher: { id: string; token: string };
let guardian: { id: string; token: string };
let stranger: { id: string; token: string };
let S1: string;
let S2: string;
let studentB: string;

const AUDIO = Buffer.alloc(4000, 7);
const http = () => request(app.getHttpServer());
const as = (token: string, school: string) => ({ Authorization: `Bearer ${token}`, 'X-School-Id': school });
async function member(school: string, role: string) {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school, role);
  const token = (await http().post('/auth/login').send({ phone: u.phone, password: PASSWORD }).expect(201)).body.access_token as string;
  return { id: u.id, token };
}
const text = (over: Record<string, unknown> = {}, token = teacher.token, school = A) =>
  http().post('/notes').set(as(token, school)).send({ id: uuidv7(), student_id: S1, body: 'ممتاز اليوم', recorded_at: new Date().toISOString(), ...over });
const voice = (over: Record<string, string> = {}, buf: Buffer = AUDIO, token = teacher.token, school = A, type = 'audio/mp4') => {
  const f = { id: uuidv7(), student_id: S1, seconds: '30', recorded_at: new Date().toISOString(), ...over };
  let r = http().post('/notes/audio').set(as(token, school));
  for (const [k, v] of Object.entries(f)) r = r.field(k, v);
  return r.attach('file', buf, { filename: 'note.m4a', contentType: type });
};

describe('teacher notes (FR-033)', () => {
  beforeAll(async () => {
    app = await createApp();
    A = (await seedSchool(admin, 'A')).id;
    B = (await seedSchool(admin, 'B')).id;
    schools.push(A, B);
    for (const s of [A, B]) await admin.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'notes',true)`, [s]);
    adminA = await member(A, 'school_admin');
    adminB = await member(B, 'school_admin');
    teacher = await member(A, 'teacher');
    otherTeacher = await member(A, 'teacher');
    guardian = await member(A, 'guardian');
    stranger = await member(A, 'guardian');
    const post = async (path: string, body: object) => (await http().post(path).set(as(adminA.token, A)).send(body).expect(201)).body;
    const H1 = (await post('/halaqat', { name: 'H1' })).id;
    const H2 = (await post('/halaqat', { name: 'H2' })).id;
    await post(`/halaqat/${H1}/teachers`, { user_id: teacher.id });
    await post(`/halaqat/${H2}/teachers`, { user_id: otherTeacher.id });
    S1 = (await post('/students', { full_name: 'Student One', gender: 'm' })).id;
    S2 = (await post('/students', { full_name: 'Student Two', gender: 'm' })).id;
    await post(`/halaqat/${H1}/enrollments`, { student_id: S1 });
    await post(`/halaqat/${H2}/enrollments`, { student_id: S2 });
    await admin.query(`INSERT INTO guardian_links (guardian_user_id, student_id, school_id) VALUES ($1,$2,$3)`, [guardian.id, S1, A]);
    studentB = await seedStudent(admin, B, 'Other School Kid');
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM teacher_notes WHERE school_id = ANY($1)`, [schools]);
    await cleanup(admin, { users, schools });
    await app.close();
    await admin.end();
  });

  it('is off until the school switches the feature on', async () => {
    await admin.query(`UPDATE feature_flags SET enabled = false WHERE school_id = $1 AND feature = 'notes'`, [A]);
    await text().expect(403);
    await admin.query(`UPDATE feature_flags SET enabled = true WHERE school_id = $1 AND feature = 'notes'`, [A]);
  });

  it('saves a text note up to 500 characters, once per id', async () => {
    const n = { id: uuidv7() };
    await text(n).expect(201).expect((r) => expect(r.body.status).toBe('accepted'));
    await text(n).expect(201).expect((r) => expect(r.body.status).toBe('duplicate'));
    await text({ body: 'x'.repeat(500) }).expect(201);
    await text({ body: 'x'.repeat(501) }).expect(422);
    await text({ body: '' }).expect(422);
    await text({ id: 'abc' }).expect(422);
  });

  it('lets only the student\'s own teacher or the school admin write', async () => {
    await text({}, otherTeacher.token).expect(404);
    await text({}, adminA.token).expect(201);
    await text({}, guardian.token).expect(403);
    await text({ student_id: studentB }).expect(404);
    await text({}, adminB.token, B).expect(404);
  });

  it('keeps a voice note of up to 60 seconds in the file store (scenario 2)', async () => {
    const id = uuidv7();
    await voice({ id }).expect(201).expect((r) => expect(r.body).toMatchObject({ status: 'accepted' }));
    await voice({ id }).expect(201).expect((r) => expect(r.body.status).toBe('duplicate'));
    await voice({ seconds: '60' }).expect(201);
    await voice({ seconds: '61' }).expect(422);
    await voice({ seconds: '0' }).expect(422);
    await voice({}, Buffer.alloc(3 * 1024 * 1024)).expect(413);
    await voice({}, AUDIO, teacher.token, A, 'text/html').expect(422);
    const row = (await admin.query(`SELECT kind, audio_seconds, audio_key FROM teacher_notes WHERE id = $1`, [id])).rows[0];
    expect(row).toMatchObject({ kind: 'audio', audio_seconds: 30 });
    expect(row.audio_key).toContain(id);
  });

  it('serves the audio only to those who may hear it (scenario 3, FR-033b)', async () => {
    const id = uuidv7();
    await voice({ id }).expect(201);
    const get = (token: string, school = A) => http().get(`/notes/${id}/audio`).set(as(token, school));
    for (const ok of [teacher.token, adminA.token, guardian.token]) {
      const r = await get(ok).buffer(true).expect(200);
      expect(r.headers['content-type']).toContain('audio/mp4');
      expect(r.headers['cache-control']).toContain('no-store');
      expect(Buffer.compare(r.body as Buffer, AUDIO)).toBe(0);
    }
    await get(otherTeacher.token).expect(404);
    await get(stranger.token).expect(404);
    await get(adminB.token, B).expect(404);
    await http().get(`/notes/${id}/audio`).expect(401);
  });

  it('lets a guardian read their own child\'s notes only (scenario 3)', async () => {
    const list = (await http().get(`/guardian/children/${S1}/notes`).set(as(guardian.token, A)).expect(200)).body.items;
    expect(list.length).toBeGreaterThan(2);
    expect(list.map((n: { kind: string }) => n.kind)).toEqual(expect.arrayContaining(['text', 'audio']));
    await http().get(`/guardian/children/${S2}/notes`).set(as(guardian.token, A)).expect(404);
    await http().get(`/guardian/children/${S1}/notes`).set(as(stranger.token, A)).expect(404);
  });

  it('lets teachers list the notes of their own students only', async () => {
    expect((await http().get(`/notes?student_id=${S1}`).set(as(teacher.token, A)).expect(200)).body.items.length).toBeGreaterThan(2);
    await http().get(`/notes?student_id=${S1}`).set(as(otherTeacher.token, A)).expect(404);
    await http().get(`/notes?student_id=${S1}`).set(as(guardian.token, A)).expect(403);
  });

  it('deletes the audio after 90 days but remembers there was a note', async () => {
    const id = uuidv7();
    await voice({ id }).expect(201);
    const svc = app.get(NotesService);
    expect(await svc.purgeAudio(new Date(Date.now() + 89 * 86_400_000))).toBe(0);
    await svc.purgeAudio(new Date(Date.now() + 91 * 86_400_000));
    const row = (await admin.query(`SELECT kind, audio_deleted_at FROM teacher_notes WHERE id = $1`, [id])).rows[0];
    expect(row.kind).toBe('audio');
    expect(row.audio_deleted_at).not.toBeNull();
    await http().get(`/notes/${id}/audio`).set(as(teacher.token, A)).expect(410);
    const listed = (await http().get(`/notes?student_id=${S1}`).set(as(teacher.token, A)).expect(200)).body.items.find((n: { id: string }) => n.id === id);
    expect(listed).toMatchObject({ kind: 'audio', audio_available: false });
  });
});

