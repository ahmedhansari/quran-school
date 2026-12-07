import ExcelJS from 'exceljs';
import { normalizePhone } from '../../common/phone.js';
import {
  EXAMPLE_PREFIX, GENDER_WORDS, MAX_ROWS, RELATION_WORDS, REQUIRED_STUDENT_COLS, REQUIRED_TEACHER_COLS,
  SHEET_STUDENTS, SHEET_TEACHERS, STUDENT_COLS, TEACHER_COLS,
} from './columns.js';

export type ImportError = { sheet: string; row: number; column?: string; code: string; message: string };
export type StudentRow = {
  row: number; full_name: string; gender: 'm' | 'f'; birth_date: string | null; halaqa_id: string | null;
  guardian: { name: string; phone: string; relation: 'father' | 'mother' | 'other' } | null;
};
export type TeacherRow = { row: number; name: string; phone: string; halaqa_id: string | null };
export type HalaqaInfo = { id: string; max: number; current: number };
export type ParseResult =
  | { fatal: 'NOT_A_WORKBOOK' | 'MISSING_SHEET' | 'MISSING_COLUMN' | 'TOO_MANY_ROWS'; detail?: string }
  | { students: StudentRow[]; teachers: TeacherRow[]; errors: ImportError[]; rowCount: number; errorRows: number };

const ARABIC_DIGITS = '٠١٢٣٤٥٦٧٨٩';
const latin = (s: string) => s.replace(/[٠-٩]/g, (d) => String(ARABIC_DIGITS.indexOf(d)));

function text(v: ExcelJS.CellValue): string {
  if (v === null || v === undefined) return '';
  if (v instanceof Date) return v.toISOString().slice(0, 10);
  if (typeof v === 'object') {
    if ('richText' in v) return v.richText.map((t) => t.text).join('').trim();
    if ('result' in v) return text(v.result as ExcelJS.CellValue);
    if ('text' in v) return String(v.text).trim();
    return '';
  }
  return String(v).trim();
}

const validYmd = (y: number, m: number, d: number) => {
  const dt = new Date(Date.UTC(y, m - 1, d));
  return y >= 1930 && dt <= new Date() && dt.getUTCFullYear() === y && dt.getUTCMonth() === m - 1 && dt.getUTCDate() === d
    ? `${y}-${String(m).padStart(2, '0')}-${String(d).padStart(2, '0')}`
    : null;
};
/** Date cell, ISO string, dd/mm/yyyy, Arabic digits, or an Excel serial number. */
export function parseDate(v: ExcelJS.CellValue): string | null | undefined {
  if (v === null || v === undefined || v === '') return undefined; // empty: fine
  if (v instanceof Date) return validYmd(v.getUTCFullYear(), v.getUTCMonth() + 1, v.getUTCDate());
  if (typeof v === 'number') {
    const d = new Date(Date.UTC(1899, 11, 30) + Math.round(v) * 86_400_000);
    return validYmd(d.getUTCFullYear(), d.getUTCMonth() + 1, d.getUTCDate());
  }
  const s = latin(text(v));
  if (!s) return undefined;
  let m = /^(\d{4})[-/.](\d{1,2})[-/.](\d{1,2})$/.exec(s);
  if (m) return validYmd(+m[1]!, +m[2]!, +m[3]!);
  m = /^(\d{1,2})[-/.](\d{1,2})[-/.](\d{4})$/.exec(s);
  return m ? validYmd(+m[3]!, +m[2]!, +m[1]!) : null;
}

const msg: Record<string, string> = {
  MISSING_NAME: 'Name is required',
  INVALID_GENDER: 'Gender must be ذكر or أنثى',
  INVALID_DATE: 'Birth date is not a valid date',
  UNKNOWN_HALAQA: 'This halaqa does not exist in the school',
  HALAQA_FULL: 'The halaqa already has its maximum number of students',
  MISSING_GUARDIAN_NAME: 'Guardian name is required when a guardian phone is given',
  INVALID_PHONE: 'Phone number is not valid',
  INVALID_RELATION: 'Relation must be أب, أم or آخر',
  DUPLICATE_IN_FILE: 'This student appears more than once in the file',
  MISSING_PHONE: 'Phone is required',
};

function headerMap(ws: ExcelJS.Worksheet): Map<string, number> {
  const m = new Map<string, number>();
  ws.getRow(1).eachCell((c, i) => m.set(text(c.value), i));
  return m;
}

export async function parseWorkbook(buf: Buffer, halaqat: Map<string, HalaqaInfo>): Promise<ParseResult> {
  const wb = new ExcelJS.Workbook();
  try {
    await wb.xlsx.load(buf as unknown as ArrayBuffer);
  } catch {
    return { fatal: 'NOT_A_WORKBOOK' };
  }
  const sheet = wb.getWorksheet(SHEET_STUDENTS);
  const tsheet = wb.getWorksheet(SHEET_TEACHERS);
  if (!sheet) return { fatal: 'MISSING_SHEET', detail: SHEET_STUDENTS };
  const sh = headerMap(sheet);
  const missing = REQUIRED_STUDENT_COLS.find((c) => !sh.has(c));
  if (missing) return { fatal: 'MISSING_COLUMN', detail: missing };
  const th = tsheet ? headerMap(tsheet) : new Map<string, number>();
  if (tsheet) {
    const tm = REQUIRED_TEACHER_COLS.find((c) => !th.has(c));
    if (tm) return { fatal: 'MISSING_COLUMN', detail: tm };
  }
  if (sheet.rowCount + (tsheet?.rowCount ?? 0) > MAX_ROWS + 10) return { fatal: 'TOO_MANY_ROWS' };

  const errors: ImportError[] = [];
  const errorRows = new Set<string>();
  const fail = (sheetName: string, row: number, code: string, column?: string) => {
    errors.push({ sheet: sheetName, row, code, message: msg[code] ?? code, ...(column ? { column } : {}) });
    errorRows.add(`${sheetName}:${row}`);
  };
  const students: StudentRow[] = [];
  const teachers: TeacherRow[] = [];
  const seats = new Map<string, number>([...halaqat.values()].map((h) => [h.id, h.current]));
  const seen = new Set<string>();
  let rowCount = 0;

  const val = (row: ExcelJS.Row, map: Map<string, number>, col: string) => (map.has(col) ? row.getCell(map.get(col)!).value : null);
  const str = (row: ExcelJS.Row, map: Map<string, number>, col: string) => text(val(row, map, col));
  const halaqaOf = (name: string, sheetName: string, r: number) => {
    if (!name) return { ok: true as const, info: null };
    const info = halaqat.get(name);
    if (!info) {
      fail(sheetName, r, 'UNKNOWN_HALAQA', STUDENT_COLS.halaqa);
      return { ok: false as const, info: null };
    }
    return { ok: true as const, info };
  };

  sheet.eachRow({ includeEmpty: false }, (row, r) => {
    if (r === 1) return;
    const cells = (row.values as ExcelJS.CellValue[]).slice(1).map(text);
    if (cells.every((c) => !c) || (str(row, sh, STUDENT_COLS.name)).startsWith(EXAMPLE_PREFIX)) return;
    rowCount++;
    const before = errors.length;
    const name = str(row, sh, STUDENT_COLS.name);
    if (!name) fail(SHEET_STUDENTS, r, 'MISSING_NAME', STUDENT_COLS.name);
    const g = GENDER_WORDS[latin(str(row, sh, STUDENT_COLS.gender)).toLowerCase()];
    if (!g) fail(SHEET_STUDENTS, r, 'INVALID_GENDER', STUDENT_COLS.gender);
    const birth = parseDate(val(row, sh, STUDENT_COLS.birth));
    if (birth === null) fail(SHEET_STUDENTS, r, 'INVALID_DATE', STUDENT_COLS.birth);
    const h = halaqaOf(str(row, sh, STUDENT_COLS.halaqa), SHEET_STUDENTS, r);

    let guardian: StudentRow['guardian'] = null;
    const gPhoneRaw = str(row, sh, STUDENT_COLS.guardianPhone);
    const gName = str(row, sh, STUDENT_COLS.guardianName);
    if (gPhoneRaw) {
      const phone = normalizePhone(latin(gPhoneRaw));
      if (!phone) fail(SHEET_STUDENTS, r, 'INVALID_PHONE', STUDENT_COLS.guardianPhone);
      if (!gName) fail(SHEET_STUDENTS, r, 'MISSING_GUARDIAN_NAME', STUDENT_COLS.guardianName);
      const relWord = str(row, sh, STUDENT_COLS.relation);
      const rel = relWord ? RELATION_WORDS[relWord.toLowerCase()] : 'other';
      if (!rel) fail(SHEET_STUDENTS, r, 'INVALID_RELATION', STUDENT_COLS.relation);
      if (phone && gName && rel) guardian = { name: gName, phone, relation: rel };
    }
    if (errors.length > before) return;

    const key = `${name.toLowerCase()}|${guardian?.phone ?? ''}`;
    if (seen.has(key)) return fail(SHEET_STUDENTS, r, 'DUPLICATE_IN_FILE', STUDENT_COLS.name);
    if (h.info) {
      const used = seats.get(h.info.id) ?? 0;
      if (used >= h.info.max) return fail(SHEET_STUDENTS, r, 'HALAQA_FULL', STUDENT_COLS.halaqa);
      seats.set(h.info.id, used + 1);
    }
    seen.add(key);
    students.push({ row: r, full_name: name, gender: g!, birth_date: birth ?? null, halaqa_id: h.info?.id ?? null, guardian });
  });

  tsheet?.eachRow({ includeEmpty: false }, (row, r) => {
    if (r === 1) return;
    const cells = (row.values as ExcelJS.CellValue[]).slice(1).map(text);
    if (cells.every((c) => !c) || str(row, th, TEACHER_COLS.name).startsWith(EXAMPLE_PREFIX)) return;
    rowCount++;
    const before = errors.length;
    const name = str(row, th, TEACHER_COLS.name);
    if (!name) fail(SHEET_TEACHERS, r, 'MISSING_NAME', TEACHER_COLS.name);
    const phoneRaw = str(row, th, TEACHER_COLS.phone);
    const phone = phoneRaw ? normalizePhone(latin(phoneRaw)) : null;
    if (!phone) fail(SHEET_TEACHERS, r, phoneRaw ? 'INVALID_PHONE' : 'MISSING_PHONE', TEACHER_COLS.phone);
    const h = halaqaOf(str(row, th, TEACHER_COLS.halaqa), SHEET_TEACHERS, r);
    if (errors.length > before) return;
    teachers.push({ row: r, name, phone: phone!, halaqa_id: h.info?.id ?? null });
  });

  errors.sort((a, b) => a.sheet.localeCompare(b.sheet, 'ar') || a.row - b.row);
  return { students, teachers, errors, rowCount, errorRows: errorRows.size };
}
