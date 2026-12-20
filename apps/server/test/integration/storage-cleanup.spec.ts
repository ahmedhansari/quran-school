import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { Test } from '@nestjs/testing';
import { randomUUID } from 'node:crypto';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';
import { FILE_STORE, type FileStore, StorageModule } from '../../src/common/storage/file-store.js';
import { StorageCleanupModule } from '../../src/modules/storage-cleanup/storage-cleanup.module.js';
import { StorageCleanupService } from '../../src/modules/storage-cleanup/storage-cleanup.service.js';
import { adminPool } from '../helpers/db.js';
import { cleanup, seedSchool, seedUser } from '../helpers/app.js';

const admin = adminPool();
let service: StorageCleanupService;
let files: FileStore;
const users: string[] = [];
const schools: string[] = [];
let school = '';
let user = '';
const day = 24 * 3_600_000;

async function seedExport(file: boolean, expiresInMs: number) {
  const id = randomUUID();
  const key = `exports/${school}/${id}.zip`;
  if (file) await files.put(key, Buffer.from('zip'));
  await admin.query(
    `INSERT INTO exports (id, school_id, requested_by, status, file_key, expires_at) VALUES ($1,$2,$3,'done',$4,$5)`,
    [id, school, user, file ? key : null, new Date(Date.now() + expiresInMs)],
  );
  return { id, key };
}
async function seedImport(ageMs: number) {
  const id = randomUUID();
  const key = `imports/${school}/${id}.xlsx`;
  await files.put(key, Buffer.from('xlsx'));
  await admin.query(
    `INSERT INTO imports (id, school_id, uploaded_by, file_key, status, created_at) VALUES ($1,$2,$3,$4,'preview',$5)`,
    [id, school, user, key, new Date(Date.now() - ageMs)],
  );
  return { id, key };
}

describe('storage cleanup', () => {
  beforeAll(async () => {
    const mod = await Test.createTestingModule({ imports: [PrismaModule, StorageModule, StorageCleanupModule] }).compile();
    await mod.init();
    service = mod.get(StorageCleanupService);
    files = mod.get(FILE_STORE);
    school = (await seedSchool(admin, 'S')).id;
    schools.push(school);
    const u = await seedUser(admin);
    user = u.id; users.push(u.id);
  });
  afterAll(async () => {
    await cleanup(admin, { users, schools });
    await admin.end();
  });

  it('deletes the files of expired exports and old imports, and keeps the rest', async () => {
    const expired = await seedExport(true, -1000);
    const live = await seedExport(true, day);
    const oldImport = await seedImport(8 * day);
    const freshImport = await seedImport(day);

    const r = await service.run();
    expect(r.exports).toBeGreaterThanOrEqual(1);
    expect(r.imports).toBeGreaterThanOrEqual(1);

    expect(await files.get(expired.key)).toBeNull();
    expect(await files.get(oldImport.key)).toBeNull();
    expect(await files.get(live.key)).not.toBeNull();
    expect(await files.get(freshImport.key)).not.toBeNull();

    const e = await admin.query(`SELECT file_key FROM exports WHERE id = $1`, [expired.id]);
    expect(e.rows[0].file_key).toBeNull();
    const i = await admin.query(`SELECT file_key FROM imports WHERE id = $1`, [oldImport.id]);
    expect(i.rows[0].file_key).toBe('deleted');
    const l = await admin.query(`SELECT file_key FROM exports WHERE id = $1`, [live.id]);
    expect(l.rows[0].file_key).toBe(live.key);
  });

  it('is idempotent: a second run has nothing of ours left to delete', async () => {
    const before = await admin.query(`SELECT count(*)::int AS n FROM exports WHERE school_id = $1 AND expires_at < now() AND file_key IS NOT NULL`, [school]);
    expect(before.rows[0].n).toBe(0);
    await service.run();
    const after = await admin.query(`SELECT count(*)::int AS n FROM imports WHERE school_id = $1 AND file_key = 'deleted'`, [school]);
    expect(after.rows[0].n).toBe(1);
  });

  it('a file already missing from storage does not stop the run or leave the row stuck', async () => {
    const gone = await seedExport(false, -1000);
    await admin.query(`UPDATE exports SET file_key = $2 WHERE id = $1`, [gone.id, gone.key]); // key set, file never written
    await service.run();
    const e = await admin.query(`SELECT file_key FROM exports WHERE id = $1`, [gone.id]);
    expect(e.rows[0].file_key).toBeNull();
  });
});
