import { execFileSync } from 'node:child_process';
import { mkdtempSync, readdirSync, readFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import pg from 'pg';
import { describe, expect, it } from 'vitest';

const server = path.resolve(import.meta.dirname, '../..');
const admin = process.env.MIGRATION_DATABASE_URL ?? 'postgresql://postgres:postgres@localhost:5432/quran_school';
const withDb = (name: string, user?: string, password?: string) => {
  const u = new URL(admin);
  u.pathname = `/${name}`;
  if (user) { u.username = user; u.password = password ?? ''; }
  return u.toString();
};
const sh = (cmd: string, args: string[], env: Record<string, string>) => execFileSync(cmd, args, { cwd: server, env: { ...process.env, ...env }, encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });

/**
 * The hosted setup keeps its backups outside the server. The promise is: if the database is deleted, a new empty one
 * plus the newest backup plus a restart of the server brings everything back, including the isolation between schools.
 */
describe('disaster recovery: the database is deleted and rebuilt from the daily backup', () => {
  it('restores the school data, and a restart re-creates the roles and grants so tenant isolation holds again', async () => {
    const dir = mkdtempSync(path.join(tmpdir(), 'dr-'));
    const key = path.join(dir, 'key.txt');
    execFileSync('age-keygen', ['-o', key], { stdio: 'pipe' });
    const recipient = readFileSync(key, 'utf8').match(/public key: (\S+)/)![1];
    const live = `dr_live_${process.pid}`, fresh = `dr_fresh_${process.pid}`;
    const root = new pg.Client({ connectionString: admin });
    await root.connect();
    const prepare = (db: string) => {
      sh('node_modules/.bin/prisma', ['migrate', 'deploy'], { MIGRATION_DATABASE_URL: withDb(db) });
      sh('node', ['scripts/apply-rls.mjs'], { MIGRATION_DATABASE_URL: withDb(db), APP_DB_PASSWORD: 'app_user' });
    };
    try {
      await root.query(`DROP DATABASE IF EXISTS ${live}`);
      await root.query(`DROP DATABASE IF EXISTS ${fresh}`);
      await root.query(`CREATE DATABASE ${live}`);
      prepare(live);

      // Two schools with one student each.
      const o = new pg.Client({ connectionString: withDb(live) });
      await o.connect();
      const ed = (await o.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES (gen_random_uuid(),'dr','qalun','dr') RETURNING id`)).rows[0].id;
      const schools: string[] = [];
      for (const name of ['مدرسة أ', 'مدرسة ب']) {
        const id = (await o.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES (gen_random_uuid(),$1,$2) RETURNING id`, [name, ed])).rows[0].id;
        schools.push(id);
        await o.query(`INSERT INTO students (id, global_student_id, school_id, full_name, gender) VALUES (gen_random_uuid(),gen_random_uuid(),$1,$2,'m')`, [id, `طالب ${name}`]);
      }
      await o.end();

      // The daily backup, then the disaster.
      const out = path.join(dir, 'out');
      sh('bash', ['scripts/backup.sh'], { BACKUP_DATABASE_URL: withDb(live), BACKUP_AGE_RECIPIENT: recipient, BACKUP_DIR: out });
      const file = path.join(out, readdirSync(out).find((f) => f.endsWith('.dump.age'))!);
      await root.query(`DROP DATABASE ${live}`);
      await expect(root.query(`SELECT 1 FROM pg_database WHERE datname = '${live}'`).then((r) => r.rowCount)).resolves.toBe(0);

      // A new empty database, the restore, and the server's own start-up steps (migrate, roles and grants).
      await root.query(`CREATE DATABASE ${fresh}`);
      sh('bash', ['scripts/restore.sh', file, withDb(fresh)], { BACKUP_AGE_IDENTITY: key });
      // Grants are deliberately not in the restore (a new server has no such roles yet): the start-up step gives them.
      const before = new pg.Client({ connectionString: withDb(fresh) });
      await before.connect();
      expect((await before.query(`SELECT has_table_privilege('app_user', 'students', 'SELECT') p`)).rows[0].p).toBe(false);
      await before.end();
      prepare(fresh);

      const owner = new pg.Client({ connectionString: withDb(fresh) });
      await owner.connect();
      expect((await owner.query(`SELECT count(*)::int n FROM students`)).rows[0].n).toBe(2);
      // The reference data and the migration history came back, so the start-up step finds nothing to redo.
      expect((await owner.query(`SELECT count(*)::int n FROM _prisma_migrations WHERE finished_at IS NOT NULL`)).rows[0].n).toBeGreaterThan(10);
      // The definer functions belong to the role that may bypass RLS again.
      expect((await owner.query(`SELECT pg_get_userbyid(proowner) o FROM pg_proc WHERE proname = 'auth_memberships'`)).rows[0].o).toBe('auth_lookup');
      await owner.end();

      // The app's own role sees only the school it asks for.
      const app = new pg.Client({ connectionString: withDb(fresh, 'app_user', 'app_user') });
      await app.connect();
      await app.query('BEGIN');
      await app.query(`SELECT set_config('app.school_id', $1, true)`, [schools[0]]);
      const seen = (await app.query(`SELECT full_name FROM students`)).rows.map((r) => r.full_name);
      await app.query('ROLLBACK');
      await app.end();
      expect(seen).toEqual(['طالب مدرسة أ']);
    } finally {
      await root.query(`DROP DATABASE IF EXISTS ${live}`);
      await root.query(`DROP DATABASE IF EXISTS ${fresh}`);
      await root.end();
    }
  }, 180_000);
});
