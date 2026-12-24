// CI only: seeds a throwaway school and an admin (platform admin + school admin) so Schemathesis can
// call the authenticated endpoints. Prints `SCHOOL_ID=...` and `PHONE=...` for the workflow.
import { randomUUID } from 'node:crypto';
import argon2 from 'argon2';
import pg from 'pg';

const url = process.env.MIGRATION_DATABASE_URL ?? 'postgresql://postgres:postgres@localhost:5432/quran_school';
const password = process.env.CONTRACT_PASSWORD ?? 'contract-test-9';
const db = new pg.Client({ connectionString: url });
await db.connect();
const edition = (await db.query(`SELECT id FROM mushaf_editions ORDER BY code LIMIT 1`)).rows[0]?.id ?? randomUUID();
if (!(await db.query(`SELECT 1 FROM mushaf_editions WHERE id = $1`, [edition])).rowCount) {
  await db.query(`INSERT INTO mushaf_editions (id, code, riwayah, name) VALUES ($1,'contract','qalun','contract')`, [edition]);
}
const school = randomUUID();
const user = randomUUID();
const phone = '+218910000000';
await db.query(`INSERT INTO schools (id, name, mushaf_edition_id) VALUES ($1,'Contract school',$2)`, [school, edition]);
await db.query(`INSERT INTO feature_flags (school_id, feature, enabled) VALUES ($1,'daily_record_v1',true),($1,'guardian_portal',true)`, [school]);
await db.query(
  `INSERT INTO users (id, phone, password_hash, display_name, is_platform_admin) VALUES ($1,$2,$3,'Contract admin',true)`,
  [user, phone, await argon2.hash(password, { type: argon2.argon2id })],
);
await db.query(`INSERT INTO memberships (user_id, school_id, role) VALUES ($1,$2,'school_admin')`, [user, school]);
await db.end();
console.log(`SCHOOL_ID=${school}`);
console.log(`PHONE=${phone}`);
console.log(`PASSWORD=${password}`);
