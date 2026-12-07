import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import { randomUUID } from 'node:crypto';
import { adminPool, appPool, withSchool } from '../helpers/db.js';

const admin = adminPool();
const app = appPool();
const schoolA = randomUUID();
const schoolB = randomUUID();

// Every school-scoped table must be isolated. `schools` itself is scoped by `id`.
const SCOPED_TABLES = [
  'memberships', 'students', 'guardian_links', 'link_codes', 'halaqat',
  'halaqa_teachers', 'sections', 'enrollments', 'feature_flags', 'imports',
  'exports', 'access_grants', 'audit_log', 'schools', 'setup_codes',
];

describe('RLS tenant isolation (T012)', () => {
  beforeAll(async () => {
    const [editionId] = [randomUUID()];
    await admin.query(
      `INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1, $2, 'qalun', 'test')`,
      [editionId, `t-${editionId}`],
    );
    for (const [id, name] of [[schoolA, 'A'], [schoolB, 'B']]) {
      await admin.query(
        `INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1, $2, $3)`,
        [id, `school-${name}`, editionId],
      );
      await admin.query(
        `INSERT INTO students (id, global_student_id, school_id, full_name, gender)
         VALUES ($1, $2, $3, $4, 'm')`,
        [randomUUID(), randomUUID(), id, `student-${name}`],
      );
    }
  });

  afterAll(async () => {
    await admin.query(`DELETE FROM students WHERE school_id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.query(`DELETE FROM schools WHERE id = ANY($1)`, [[schoolA, schoolB]]);
    await admin.end();
    await app.end();
  });

  it('app_user cannot bypass RLS', async () => {
    const { rows } = await app.query(
      `SELECT rolbypassrls, rolsuper FROM pg_roles WHERE rolname = current_user`,
    );
    expect(rows[0]).toEqual({ rolbypassrls: false, rolsuper: false });
  });

  it('fails closed: no app.school_id means zero rows', async () => {
    const r = await withSchool(app, null, (c) => c.query('SELECT * FROM students'));
    expect(r.rowCount).toBe(0);
    const s = await withSchool(app, null, (c) => c.query('SELECT * FROM schools'));
    expect(s.rowCount).toBe(0);
  });

  it('school A sees only its own rows', async () => {
    const r = await withSchool(app, schoolA, (c) => c.query('SELECT full_name FROM students'));
    expect(r.rows).toEqual([{ full_name: 'student-A' }]);
    const s = await withSchool(app, schoolA, (c) => c.query('SELECT name FROM schools'));
    expect(s.rows).toEqual([{ name: 'school-A' }]);
  });

  it('school A cannot insert a row for school B (WITH CHECK)', async () => {
    await expect(
      withSchool(app, schoolA, (c) =>
        c.query(
          `INSERT INTO students (id, global_student_id, school_id, full_name, gender)
           VALUES ($1, $2, $3, 'intruder', 'm')`,
          [randomUUID(), randomUUID(), schoolB],
        ),
      ),
    ).rejects.toThrow(/row-level security/);
  });

  it('school A cannot update or delete school B rows', async () => {
    const u = await withSchool(app, schoolA, (c) =>
      c.query(`UPDATE students SET full_name = 'x' WHERE school_id = $1`, [schoolB]),
    );
    expect(u.rowCount).toBe(0);
    const d = await withSchool(app, schoolA, (c) =>
      c.query(`DELETE FROM students WHERE school_id = $1`, [schoolB]),
    );
    expect(d.rowCount).toBe(0);
  });

  it.each(SCOPED_TABLES)('table %s has RLS enabled and forced', async (table) => {
    const { rows } = await admin.query(
      `SELECT relrowsecurity, relforcerowsecurity FROM pg_class WHERE relname = $1`,
      [table],
    );
    expect(rows[0]).toEqual({ relrowsecurity: true, relforcerowsecurity: true });
  });
});
