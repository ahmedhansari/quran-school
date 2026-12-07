// pnpm db:rls: creates the app_user role (no BYPASSRLS) and applies prisma/rls/*.sql.
import { readdirSync, readFileSync } from 'node:fs';
import { join } from 'node:path';
import pg from 'pg';

const url =
  process.env.MIGRATION_DATABASE_URL ??
  'postgresql://postgres:postgres@localhost:5432/quran_school';
const password = process.env.APP_DB_PASSWORD ?? 'app_user';
const dir = join(import.meta.dirname, '..', 'prisma', 'rls');

const client = new pg.Client({ connectionString: url });
await client.connect();
try {
  const lit = (s) => `'${s.replaceAll("'", "''")}'`;
  await client.query(`DO $$ BEGIN
    IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'app_user') THEN
      CREATE ROLE app_user LOGIN NOSUPERUSER NOBYPASSRLS NOCREATEDB NOCREATEROLE;
    END IF; END $$`);
  await client.query(`ALTER ROLE app_user WITH LOGIN NOSUPERUSER NOBYPASSRLS PASSWORD ${lit(password)}`);
  for (const f of readdirSync(dir).filter((f) => f.endsWith('.sql')).sort()) {
    await client.query(readFileSync(join(dir, f), 'utf8'));
    console.log(`applied ${f}`);
  }
} finally {
  await client.end();
}
