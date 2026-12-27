// Start command on a hosting service with no shell step of its own (Render's free plan has no pre-deploy command):
// prepare the database, then run the server. Safe to run on every start: migrations, grants and reference data
// are all idempotent.
//   MIGRATION_DATABASE_URL  owner connection (Neon "direct" URL): migrations and grants
//   APP_DB_PASSWORD         password given to the `app_user` role, which the server connects as (no BYPASSRLS)
//   DATABASE_URL            optional: built from the two above when absent
//   PLATFORM_ADMIN_PHONE / _NAME / _PASSWORD   optional: the first platform admin (see platform-admin.mjs)
import { spawnSync } from 'node:child_process';
import { pathToFileURL } from 'node:url';
import pg from 'pg';
import { ensurePlatformAdmin } from './platform-admin.mjs';

/** The owner's URL with the user and password replaced by `app_user`'s. Same host, database and options. */
export function appDatabaseUrl(migrationUrl, password) {
  if (!migrationUrl) throw new Error('MIGRATION_DATABASE_URL is required');
  if (!password) throw new Error('APP_DB_PASSWORD is required');
  const u = new URL(migrationUrl);
  u.username = 'app_user';
  u.password = password;
  return u.toString();
}

function run(cmd, args) {
  console.log(`> ${cmd} ${args.join(' ')}`);
  const r = spawnSync(cmd, args, { stdio: 'inherit', env: process.env });
  if (r.status !== 0) throw new Error(`${cmd} ${args[0] ?? ''} failed`);
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  process.env.DATABASE_URL ||= appDatabaseUrl(process.env.MIGRATION_DATABASE_URL, process.env.APP_DB_PASSWORD);
  run('node_modules/.bin/prisma', ['migrate', 'deploy']);
  run('node', ['scripts/apply-rls.mjs']);
  run('node', ['dist/modules/mushaf/seed-cli.js']);
  if (process.env.PLATFORM_ADMIN_PHONE) {
    const pool = new pg.Pool({ connectionString: process.env.MIGRATION_DATABASE_URL, max: 1 });
    try {
      const done = await ensurePlatformAdmin(pool, { phone: process.env.PLATFORM_ADMIN_PHONE, name: process.env.PLATFORM_ADMIN_NAME, password: process.env.PLATFORM_ADMIN_PASSWORD });
      console.log(`platform admin: ${done}`);
    } finally {
      await pool.end();
    }
  }
  // main.ts starts listening when imported; running in this process means the stop signal reaches the server.
  await import('../dist/main.js');
}
