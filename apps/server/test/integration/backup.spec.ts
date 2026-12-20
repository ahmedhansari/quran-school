import { execFileSync, spawnSync } from 'node:child_process';
import { mkdtempSync, readdirSync, readFileSync, writeFileSync, utimesSync } from 'node:fs';
import { tmpdir } from 'node:os';
import path from 'node:path';
import pg from 'pg';
import { describe, expect, it } from 'vitest';

const scripts = path.resolve(import.meta.dirname, '../../scripts');
const admin = process.env.MIGRATION_DATABASE_URL ?? 'postgresql://postgres:postgres@localhost:5432/quran_school';
const withDb = (name: string) => { const u = new URL(admin); u.pathname = `/${name}`; return u.toString(); };

describe('encrypted backup and restore', () => {
  it('backs up encrypted, restores into a fresh DB, and prunes old backups', async () => {
    const dir = mkdtempSync(path.join(tmpdir(), 'bk-'));
    const key = path.join(dir, 'key.txt');
    execFileSync('age-keygen', ['-o', key], { encoding: 'utf8', stdio: ['ignore', 'pipe', 'pipe'] });
    const recipient = readFileSync(key, 'utf8').match(/public key: (\S+)/)![1];
    const out = path.join(dir, 'out');

    const src = `bk_src_${process.pid}`, dst = `bk_dst_${process.pid}`;
    const root = new pg.Client({ connectionString: admin }); await root.connect();
    await root.query(`DROP DATABASE IF EXISTS ${src}`); await root.query(`DROP DATABASE IF EXISTS ${dst}`);
    await root.query(`CREATE DATABASE ${src}`);
    const s = new pg.Client({ connectionString: withDb(src) }); await s.connect();
    await s.query(`CREATE TABLE t(id int primary key, v text); INSERT INTO t VALUES (1,'سورة الفاتحة'),(2,'x')`);
    await s.end();

    try {
      const env = { ...process.env, BACKUP_DATABASE_URL: withDb(src), BACKUP_AGE_RECIPIENT: recipient, BACKUP_DIR: out, BACKUP_KEEP_DAYS: '7' };
      execFileSync('bash', [path.join(scripts, 'backup.sh')], { env });
      const files = readdirSync(out).filter((f) => f.endsWith('.dump.age'));
      expect(files).toHaveLength(1);
      // ciphertext must not contain plaintext
      expect(readFileSync(path.join(out, files[0])).includes(Buffer.from('PGDMP'))).toBe(false);

      // restore without the key must fail
      const bad = spawnSync('bash', [path.join(scripts, 'restore.sh'), path.join(out, files[0]), withDb(dst)], { env: { ...process.env, BACKUP_AGE_IDENTITY: '/nonexistent' } });
      expect(bad.status).not.toBe(0);

      await root.query(`CREATE DATABASE ${dst}`);
      execFileSync('bash', [path.join(scripts, 'restore.sh'), path.join(out, files[0]), withDb(dst)], { env: { ...process.env, BACKUP_AGE_IDENTITY: key } });
      const d = new pg.Client({ connectionString: withDb(dst) }); await d.connect();
      const r = await d.query('SELECT id, v FROM t ORDER BY id'); await d.end();
      expect(r.rows).toEqual([{ id: 1, v: 'سورة الفاتحة' }, { id: 2, v: 'x' }]);

      // pruning: an old file is removed on the next run
      const old = path.join(out, 'quran-school-20200101T000000Z.dump.age');
      writeFileSync(old, 'x'); utimesSync(old, new Date('2020-01-01'), new Date('2020-01-01'));
      execFileSync('bash', [path.join(scripts, 'backup.sh')], { env });
      expect(readdirSync(out)).not.toContain('quran-school-20200101T000000Z.dump.age');
    } finally {
      await root.query(`DROP DATABASE IF EXISTS ${src}`); await root.query(`DROP DATABASE IF EXISTS ${dst}`); await root.end();
    }
  });
});
