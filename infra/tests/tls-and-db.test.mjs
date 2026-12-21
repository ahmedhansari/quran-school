import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const nginxConfPath = path.resolve('infra/proxy/nginx.conf');
const initSqlPath = path.resolve('infra/db/init-databases.sql');
const stagingEnvPath = path.resolve('infra/env/.env.staging.example');
const prodEnvPath = path.resolve('infra/env/.env.prod.example');

test('T009: reverse proxy enforces TLS 1.2+ only', () => {
  assert.equal(fs.existsSync(nginxConfPath), true, 'nginx.conf must exist');
  const conf = fs.readFileSync(nginxConfPath, 'utf8');

  assert.match(conf, /ssl_protocols\s+TLSv1\.2\s+TLSv1\.3;/);
  assert.doesNotMatch(conf, /TLSv1(\.0|\.1)?\b(?!\.2|\.3)/);
});

test('T009: staging and production use separate databases', () => {
  assert.equal(fs.existsSync(initSqlPath), true, 'init-databases.sql must exist');
  assert.equal(fs.existsSync(stagingEnvPath), true, '.env.staging.example must exist');
  assert.equal(fs.existsSync(prodEnvPath), true, '.env.prod.example must exist');

  const initSql = fs.readFileSync(initSqlPath, 'utf8');
  assert.match(initSql, /CREATE DATABASE quran_school_staging;/i);
  assert.match(initSql, /CREATE DATABASE quran_school_prod;/i);

  const stagingEnv = fs.readFileSync(stagingEnvPath, 'utf8');
  const prodEnv = fs.readFileSync(prodEnvPath, 'utf8');

  const stagingDb = stagingEnv.match(/DATABASE_URL=.*\/([^\s?]+)/)?.[1];
  const prodDb = prodEnv.match(/DATABASE_URL=.*\/([^\s?]+)/)?.[1];
  assert.ok(stagingDb, 'staging DATABASE_URL must specify a database name');
  assert.ok(prodDb, 'prod DATABASE_URL must specify a database name');
  assert.notEqual(stagingDb, prodDb);
});
