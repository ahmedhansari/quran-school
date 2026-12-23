import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { createVerify, generateKeyPairSync } from 'node:crypto';
import request from 'supertest';
import { adminPool } from '../helpers/db.js';
import { PASSWORD, cleanup, createApp, seedMembership, seedSchool, seedUser } from '../helpers/app.js';
import { PushSender } from '../../src/modules/notifications/push-sender.js';
import { PrismaService } from '../../src/common/prisma/prisma.service.js';

const admin = adminPool();
let app: INestApplication;
const users: string[] = [];
const schools: string[] = [];
let school: { id: string };

const http = () => request(app.getHttpServer());
const bearer = (t: string) => ({ Authorization: `Bearer ${t}` });
async function signedIn(role: string, device = 'phone-1') {
  const u = await seedUser(admin);
  users.push(u.id);
  await seedMembership(admin, u.id, school.id, role);
  const s = (await http().post('/auth/login').set('X-Device-Id', device).send({ phone: u.phone, password: PASSWORD }).expect(201)).body;
  return { ...u, access: s.access_token as string, refresh: s.refresh_token as string };
}
const tokensOf = async (userId: string) =>
  (await admin.query(`SELECT token, device_id FROM push_tokens WHERE user_id = $1 ORDER BY token`, [userId])).rows;

const { privateKey, publicKey } = generateKeyPairSync('rsa', { modulusLength: 2048 });
const account = { project_id: 'test-project', client_email: 'push@test-project.example', private_key: privateKey.export({ type: 'pkcs8', format: 'pem' }) as string };

/** Stands in for Google: one access token, then one answer per message. */
function google(answer: (token: string) => number = () => 200) {
  const sent: { url: string; auth?: string; body: string }[] = [];
  const fetch = async (url: string, init: { headers: Record<string, string>; body: string }) => {
    sent.push({ url, auth: init.headers.Authorization, body: init.body });
    if (url.includes('oauth2')) return new Response(JSON.stringify({ access_token: 'at-1', expires_in: 3600 }), { status: 200 });
    const status = answer(JSON.parse(init.body).message.token);
    return new Response(status === 404 ? JSON.stringify({ error: { details: [{ errorCode: 'UNREGISTERED' }] } }) : '{}', { status });
  };
  return { sent, fetch: fetch as unknown as typeof globalThis.fetch };
}

describe('phone notifications (T251)', () => {
  beforeAll(async () => {
    app = await createApp();
    school = await seedSchool(admin, 'Push');
    schools.push(school.id);
  });
  afterAll(async () => {
    await app.close();
    await admin.query(`DELETE FROM push_tokens WHERE user_id = ANY($1)`, [users]);
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('a signed-in device registers its token; a token moves with whoever signs in last', async () => {
    const a = await signedIn('guardian');
    const b = await signedIn('guardian');
    await http().put('/me/push-token').send({ token: 'tok-shared', device_id: 'phone-1' }).expect(401);
    await http().put('/me/push-token').set(bearer(a.access)).send({ token: 'tok-old', device_id: 'phone-1' }).expect(200);
    await http().put('/me/push-token').set(bearer(a.access)).send({ token: 'tok-shared', device_id: 'phone-1' }).expect(200);
    expect(await tokensOf(a.id)).toEqual([{ token: 'tok-shared', device_id: 'phone-1' }]);
    await http().put('/me/push-token').set(bearer(b.access)).send({ token: 'tok-shared', device_id: 'phone-1' }).expect(200);
    expect(await tokensOf(a.id)).toEqual([]);
    await http().put('/me/push-token').set(bearer(b.access)).send({ device_id: 'phone-1' }).expect(422);
  });

  it('signing out forgets that device', async () => {
    const u = await signedIn('guardian', 'phone-9');
    await http().put('/me/push-token').set(bearer(u.access)).send({ token: 'tok-out', device_id: 'phone-9' }).expect(200);
    await http().post('/auth/logout').send({ refresh_token: u.refresh }).expect(204);
    expect(await tokensOf(u.id)).toEqual([]);
  });

  it('a withdrawn device is forgotten and cannot register again', async () => {
    const boss = await signedIn('school_admin', 'desk');
    const t = await signedIn('teacher', 'lost-phone');
    await http().put('/me/push-token').set(bearer(t.access)).send({ token: 'tok-lost', device_id: 'lost-phone' }).expect(200);
    await http().post(`/members/${t.id}/devices/lost-phone/revoke`).set({ ...bearer(boss.access), 'X-School-Id': school.id }).expect(201);
    expect(await tokensOf(t.id)).toEqual([]);
    await http().put('/me/push-token').set(bearer(t.access)).send({ token: 'tok-lost', device_id: 'lost-phone' }).expect(401);
  });

  it('sends an Arabic message to each of the person\'s devices and drops dead tokens', async () => {
    const u = await signedIn('guardian');
    await http().put('/me/push-token').set(bearer(u.access)).send({ token: 'tok-live', device_id: 'd1' }).expect(200);
    await http().put('/me/push-token').set(bearer(u.access)).send({ token: 'tok-dead', device_id: 'd2' }).expect(200);
    const g = google((token) => (token === 'tok-dead' ? 404 : 200));
    const sender = new PushSender(app.get(PrismaService), account, g.fetch);
    await sender.send([{ user_id: u.id, kind: 'absence', data: { student_name: 'أحمد', date: '2026-12-23', slot: 1 } }]);

    const [auth, ...messages] = g.sent;
    const jwt = new URLSearchParams(auth.body).get('assertion')!.split('.');
    expect(createVerify('RSA-SHA256').update(`${jwt[0]}.${jwt[1]}`).verify(publicKey, jwt[2], 'base64url')).toBe(true);
    expect(JSON.parse(Buffer.from(jwt[1], 'base64url').toString())).toMatchObject({ iss: account.client_email, scope: 'https://www.googleapis.com/auth/firebase.messaging' });
    expect(messages).toHaveLength(2);
    expect(messages[0].url).toBe('https://fcm.googleapis.com/v1/projects/test-project/messages:send');
    expect(messages[0].auth).toBe('Bearer at-1');
    expect(JSON.parse(messages[0].body).message.notification.body).toContain('أحمد');
    expect(await tokensOf(u.id)).toEqual([{ token: 'tok-live', device_id: 'd1' }]);
  });

  it('does nothing without credentials, and never fails the caller', async () => {
    const u = await signedIn('guardian');
    await http().put('/me/push-token').set(bearer(u.access)).send({ token: 'tok-x', device_id: 'd1' }).expect(200);
    const g = google();
    await new PushSender(app.get(PrismaService), null, g.fetch).send([{ user_id: u.id, kind: 'daily', data: {} }]);
    expect(g.sent).toEqual([]);
    const broken = (async () => { throw new Error('offline'); }) as unknown as typeof globalThis.fetch;
    await expect(new PushSender(app.get(PrismaService), account, broken).send([{ user_id: u.id, kind: 'daily', data: {} }])).resolves.toBeUndefined();
  });
});
