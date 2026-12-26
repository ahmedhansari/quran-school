import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { appDatabaseUrl } from '../../apps/server/scripts/start-hosted.mjs';

const read = (p) => fs.readFileSync(path.resolve(p), 'utf8');

test('hosted start: the app connects as app_user to the same database the owner migrates', () => {
  assert.equal(
    appDatabaseUrl('postgresql://owner:p%40ss@ep-x.neon.tech/quran?sslmode=require', 'se cret/1'),
    'postgresql://app_user:se%20cret%2F1@ep-x.neon.tech/quran?sslmode=require',
  );
  assert.throws(() => appDatabaseUrl('postgresql://o:p@h/db', ''), /APP_DB_PASSWORD/);
  assert.throws(() => appDatabaseUrl('', 'x'), /MIGRATION_DATABASE_URL/);
});

test('render.yaml: a free Docker web service with a health check, free Redis, and no secret written in the file', () => {
  const y = read('render.yaml');
  assert.match(y, /runtime:\s*docker/);
  assert.match(y, /plan:\s*free/);
  assert.match(y, /dockerfilePath:\s*\.\/apps\/server\/Dockerfile/);
  assert.match(y, /healthCheckPath:\s*\/api\/v1\/health/);
  assert.match(y, /type:\s*keyvalue/);
  assert.match(y, /key:\s*JWT_SECRET\s*\n\s*generateValue:\s*true/);
  assert.match(y, /key:\s*APP_DB_PASSWORD\s*\n\s*generateValue:\s*true/);
  assert.match(y, /key:\s*TRUST_PROXY\s*\n\s*value:\s*"?1"?/);
  for (const k of ['MIGRATION_DATABASE_URL', 'PLATFORM_ADMIN_PHONE', 'PLATFORM_ADMIN_PASSWORD', 'S3_BUCKET', 'S3_ACCESS_KEY_ID', 'S3_SECRET_ACCESS_KEY']) {
    assert.match(y, new RegExp(`key:\\s*${k}\\s*\\n\\s*sync:\\s*false`), `${k} is typed in the Render dashboard, never committed`);
  }
  assert.doesNotMatch(y, /postgres(ql)?:\/\/\w+:\w+@/, 'no connection string with a password');
});

test('Dockerfile: builds from the repository root and starts through the hosted start script', () => {
  const d = read('apps/server/Dockerfile');
  assert.match(d, /FROM node:22/);
  assert.match(d, /pnpm install --frozen-lockfile/);
  assert.match(d, /prisma generate/);
  assert.match(d, /packages/, 'the Quran data is part of the image');
  assert.match(d, /start-hosted\.mjs/);
  assert.equal(fs.existsSync('.dockerignore'), true);
  assert.match(read('.dockerignore'), /node_modules/);
});

test('daily backup workflow: scheduled, encrypted for a public key, kept outside the server, private key never used', () => {
  const w = read('.github/workflows/backup-daily.yml');
  assert.match(w, /schedule:\s*\n\s*-\s*cron:/);
  assert.match(w, /workflow_dispatch:/);
  assert.match(w, /BACKUP_DATABASE_URL/);
  assert.match(w, /BACKUP_AGE_RECIPIENT/);
  assert.match(w, /scripts\/backup\.sh/);
  assert.match(w, /upload-artifact/);
  assert.doesNotMatch(w, /AGE_IDENTITY|AGE_PRIVATE|age-keygen/, 'the private key must never be in the workflow');
  assert.match(w, /exit 1/, 'a missing secret fails the run, so a silent no-backup cannot happen');
});
