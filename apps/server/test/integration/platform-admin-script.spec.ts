import type { INestApplication } from '@nestjs/common';
import request from 'supertest';
import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { ensurePlatformAdmin } from '../../scripts/platform-admin.mjs';
import { adminPool } from '../helpers/db.js';
import { normalizePhone } from '../../src/common/phone.js';
import { createApp } from '../helpers/app.js';

const admin = adminPool();
let app: INestApplication;
const phone = `+2189${String(Date.now()).slice(-8)}`;

describe('the first platform admin of a hosted server (there is no other way to create one)', () => {
  beforeAll(async () => {
    app = await createApp();
  });
  afterAll(async () => {
    await admin.query(`DELETE FROM refresh_tokens WHERE user_id IN (SELECT id FROM users WHERE phone = $1)`, [phone]);
    await admin.query(`DELETE FROM login_attempts WHERE phone = $1`, [phone]);
    await admin.query(`DELETE FROM audit_log WHERE actor_user_id IN (SELECT id FROM users WHERE phone = $1)`, [phone]);
    await admin.query(`DELETE FROM users WHERE phone = $1`, [phone]);
    await app.close();
    await admin.end();
  });

  const login = (password: string) => request(app.getHttpServer()).post('/auth/login').set('X-App-Version', '1.2.0').send({ phone, password });

  it('creates the admin, who can sign in and is a platform admin', async () => {
    expect(await ensurePlatformAdmin(admin, { phone, name: 'أحمد', password: 'first-password-1' }, normalizePhone)).toBe('created');
    const res = await login('first-password-1').expect(201);
    expect(res.body.user).toMatchObject({ display_name: 'أحمد', is_platform_admin: true });
  });

  it('is safe on every start: it changes nothing for an admin that exists, and never resets a password', async () => {
    expect(await ensurePlatformAdmin(admin, { phone, name: 'غيره', password: 'another-password-2' }, normalizePhone)).toBe('unchanged');
    await login('first-password-1').expect(201);
    await login('another-password-2').expect(401);
  });

  it('makes an existing ordinary user the platform admin without touching the password', async () => {
    await admin.query(`UPDATE users SET is_platform_admin = false WHERE phone = $1`, [phone]);
    expect(await ensurePlatformAdmin(admin, { phone, name: 'x', password: 'y' }, normalizePhone)).toBe('promoted');
    const res = await login('first-password-1').expect(201);
    expect(res.body.user.is_platform_admin).toBe(true);
  });

  it('refuses a weak password or a phone number that is not valid', async () => {
    await expect(ensurePlatformAdmin(admin, { phone: '123', name: 'x', password: 'long-enough-pass' }, normalizePhone)).rejects.toThrow('PLATFORM_ADMIN_PHONE');
    await expect(ensurePlatformAdmin(admin, { phone: '+218911112222', name: 'x', password: 'short' }, normalizePhone)).rejects.toThrow('at least 10');
  });
});
