import { strToU8, zipSync } from 'fflate';

/** Tables in a school export. Add new school-scoped tables here. Secrets (hashes, codes) are never exported. */
export const EXPORT_TABLES: { name: string; sql: string }[] = [
  { name: 'users', sql: 'SELECT id, phone, display_name, locale, created_at FROM users WHERE id IN (SELECT user_id FROM memberships) ORDER BY id' },
  { name: 'memberships', sql: 'SELECT * FROM memberships ORDER BY id' },
  { name: 'students', sql: 'SELECT * FROM students ORDER BY id' },
  { name: 'guardian_links', sql: 'SELECT * FROM guardian_links ORDER BY 1, 2' },
  { name: 'sections', sql: 'SELECT * FROM sections ORDER BY id' },
  { name: 'halaqat', sql: 'SELECT * FROM halaqat ORDER BY id' },
  { name: 'halaqa_teachers', sql: 'SELECT * FROM halaqa_teachers ORDER BY 1, 2' },
  { name: 'enrollments', sql: 'SELECT * FROM enrollments ORDER BY id' },
  { name: 'access_grants', sql: 'SELECT * FROM access_grants ORDER BY id' },
  { name: 'feature_flags', sql: 'SELECT * FROM feature_flags ORDER BY 1, 2' },
  { name: 'imports', sql: 'SELECT * FROM imports ORDER BY id' },
  { name: 'audit_log', sql: 'SELECT * FROM audit_log ORDER BY id' },
];

type Row = Record<string, unknown>;

const cell = (v: unknown): string => {
  if (v === null || v === undefined) return '';
  const s = v instanceof Date ? v.toISOString() : typeof v === 'object' ? JSON.stringify(v, replacer) : String(v as string | number | boolean | bigint);
  return /[",\r\n]/.test(s) ? `"${s.replaceAll('"', '""')}"` : s;
};
// BigInt (audit_log ids) is not JSON-serialisable by default.
const replacer = (_k: string, v: unknown) => (typeof v === 'bigint' ? v.toString() : v);

/** CSV with a UTF-8 BOM so Excel shows Arabic correctly. An empty table has no header (no rows to read it from). */
export function toCsv(rows: Row[]): string {
  if (!rows.length) return '\ufeff';
  const cols = Object.keys(rows[0]!);
  const lines = [cols.join(','), ...rows.map((r) => cols.map((c) => cell(r[c])).join(','))];
  return '\ufeff' + lines.join('\r\n') + '\r\n';
}
export const toJson = (rows: Row[]) => JSON.stringify(rows, replacer, 2);

export function buildZip(schoolId: string, data: Record<string, Row[]>, generatedAt: Date): Uint8Array {
  const files: Record<string, Uint8Array> = {};
  const counts: Record<string, number> = {};
  for (const [name, rows] of Object.entries(data)) {
    files[`${name}.csv`] = strToU8(toCsv(rows));
    files[`${name}.json`] = strToU8(toJson(rows));
    counts[name] = rows.length;
  }
  files['manifest.json'] = strToU8(JSON.stringify({ school_id: schoolId, generated_at: generatedAt.toISOString(), tables: counts }, null, 2));
  return zipSync(files);
}
