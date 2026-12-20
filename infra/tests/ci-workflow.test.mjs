import test from 'node:test';
import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';

const ciPath = path.resolve('.github/workflows/ci.yml');

test('T006: ci.yml exists and includes all required checks', () => {
  assert.equal(fs.existsSync(ciPath), true, 'ci.yml must exist');
  const content = fs.readFileSync(ciPath, 'utf8');

  assert.match(content, /pull_request:/);
  assert.match(content, /pnpm\s+.*lint/);
  assert.match(content, /pnpm\s+test\b/);
  assert.match(content, /pnpm\s+test:isolation/);
  assert.match(content, /pnpm\s+audit/);

  assert.match(content, /flutter\s+analyze/);
  assert.match(content, /flutter\s+test/);
  assert.match(content, /dart\s+pub\s+outdated/);

  assert.match(content, /schemathesis/i);
  assert.doesNotMatch(content, /continue-on-error:\s*true/);
});
