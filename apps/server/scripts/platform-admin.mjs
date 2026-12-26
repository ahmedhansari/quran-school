// The first platform admin of a hosted server. A fresh database has no user at all and the platform screens
// (create schools, switch modules on) need one, so the start script creates it from PLATFORM_ADMIN_PHONE,
// PLATFORM_ADMIN_NAME and PLATFORM_ADMIN_PASSWORD. Safe on every start: an existing user keeps their password.
import argon2 from 'argon2';

const MIN_PASSWORD = 10;

/** Returns 'created', 'promoted' (an ordinary user became platform admin) or 'unchanged'. */
export async function ensurePlatformAdmin(pool, { phone, name, password }, normalize) {
  normalize ??= (await import('../dist/common/phone.js')).normalizePhone;
  const e164 = normalize(phone);
  if (!e164) throw new Error('PLATFORM_ADMIN_PHONE is not a valid phone number');
  const existing = (await pool.query('SELECT id, is_platform_admin FROM users WHERE phone = $1', [e164])).rows[0];
  if (existing) {
    if (existing.is_platform_admin) return 'unchanged';
    await pool.query('UPDATE users SET is_platform_admin = true WHERE id = $1', [existing.id]);
    return 'promoted';
  }
  if (!password || password.length < MIN_PASSWORD) throw new Error(`PLATFORM_ADMIN_PASSWORD must be at least ${MIN_PASSWORD} characters`);
  const hash = await argon2.hash(password, { type: argon2.argon2id });
  await pool.query('INSERT INTO users (phone, password_hash, display_name, is_platform_admin) VALUES ($1,$2,$3,true)', [e164, hash, name || 'مشرف المنصة']);
  return 'created';
}
