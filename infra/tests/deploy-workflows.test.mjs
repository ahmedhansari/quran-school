import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const stagingPath = path.resolve('.github/workflows/deploy-staging.yml');
const prodPath = path.resolve('.github/workflows/deploy-prod.yml');

test('T007: deploy-staging.yml builds and deploys server Docker image', () => {
  assert.equal(fs.existsSync(stagingPath), true, 'deploy-staging.yml must exist');
  const content = fs.readFileSync(stagingPath, 'utf8');

  assert.match(content, /docker\/build-push-action|docker\s+build/);
  assert.match(content, /apps\/server/);
  assert.match(content, /environment:\s*staging/);
});

test('T007: deploy-prod.yml deploys server Docker image with manual approval environment', () => {
  assert.equal(fs.existsSync(prodPath), true, 'deploy-prod.yml must exist');
  const content = fs.readFileSync(prodPath, 'utf8');

  assert.match(content, /docker\/build-push-action|docker\s+build/);
  assert.match(content, /apps\/server/);
  assert.match(content, /environment:\s*production/);
  assert.match(content, /workflow_dispatch:/);
});
