import pg from 'pg';

/** Superuser/owner connection: used only to seed and clean test data (bypasses RLS). */
export const adminUrl =
  process.env.MIGRATION_DATABASE_URL ??
  'postgresql://postgres:postgres@localhost:5432/quran_school';

/** Application connection: `app_user` has no BYPASSRLS, exactly like production. */
export const appUrl =
  process.env.DATABASE_URL ??
  'postgresql://app_user:app_user@localhost:5432/quran_school';

export function adminPool() {
  return new pg.Pool({ connectionString: adminUrl, max: 2 });
}
export function appPool() {
  return new pg.Pool({ connectionString: appUrl, max: 2 });
}

/** Run `fn` inside a transaction with `app.school_id` set (SET LOCAL semantics). */
export async function withSchool<T>(
  pool: pg.Pool,
  schoolId: string | null,
  fn: (c: pg.PoolClient) => Promise<T>,
): Promise<T> {
  const c = await pool.connect();
  try {
    await c.query('BEGIN');
    if (schoolId) await c.query(`SELECT set_config('app.school_id', $1, true)`, [schoolId]);
    const r = await fn(c);
    await c.query('COMMIT');
    return r;
  } catch (e) {
    await c.query('ROLLBACK');
    throw e;
  } finally {
    c.release();
  }
}
