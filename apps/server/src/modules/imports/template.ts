import ExcelJS from 'exceljs';
import {
  EXAMPLE_PREFIX, SHEET_HELP, SHEET_LISTS, SHEET_STUDENTS, SHEET_TEACHERS, STUDENT_COLS, TEACHER_COLS,
} from './columns.js';

const LAST = 2001;
const HELP = [
  'كيف تملأ القالب',
  'الورقة «الطلاب»: صف لكل طالب. الاسم والجنس مطلوبان، والباقي اختياري.',
  'الجنس: اختر ذكر أو أنثى من القائمة.',
  'تاريخ الميلاد: ميلادي بأي صيغة معتادة مثل 2014-03-15 أو 15/03/2014.',
  'الحلقة: اختر من القائمة. يجب أن تكون الحلقة موجودة في المدرسة، وأقصى عدد في الحلقة 20 طالباً.',
  'ولي الأمر: إن كتبت هاتفه فاكتب اسمه أيضاً. أرقام الهاتف تُقبل بصيغة 09xxxxxxxx أو +2189xxxxxxxx.',
  'إخوة بولي أمر واحد: اكتب هاتف ولي الأمر نفسه في صفوفهم فيُنشأ حساب واحد له.',
  'ولي أمر له حساب مسبق: يُربط الطالب بحسابه ولا يُنشأ حساب مكرر.',
  'الورقة «المعلمون»: صف لكل معلم، الاسم والهاتف مطلوبان.',
  'الصف الثاني في كل ورقة مثال يُتجاهل (يبدأ بكلمة «مثال:»)، يمكنك تركه أو حذفه.',
  'بعد الرفع تظهر معاينة بالأخطاء وأرقام صفوفها، ولا يُحفظ شيء حتى تضغط حفظ.',
];

/** Builds the school's template: Arabic headers, an example row, dropdowns, and this school's halaqat. */
export async function buildTemplate(halaqatNames: string[]): Promise<Buffer> {
  const wb = new ExcelJS.Workbook();
  const students = wb.addWorksheet(SHEET_STUDENTS, { views: [{ rightToLeft: true, state: 'frozen', ySplit: 1 }] });
  const teachers = wb.addWorksheet(SHEET_TEACHERS, { views: [{ rightToLeft: true, state: 'frozen', ySplit: 1 }] });
  const help = wb.addWorksheet(SHEET_HELP, { views: [{ rightToLeft: true }] });
  const lists = wb.addWorksheet(SHEET_LISTS, { state: 'hidden' });

  halaqatNames.forEach((n, i) => (lists.getCell(i + 1, 1).value = n));
  const halaqaList = halaqatNames.length ? [`'${SHEET_LISTS}'!$A$1:$A$${halaqatNames.length}`] : null;

  const head = (ws: ExcelJS.Worksheet, titles: string[], example: (string | null)[]) => {
    const h = ws.addRow(titles);
    h.font = { bold: true };
    h.fill = { type: 'pattern', pattern: 'solid', fgColor: { argb: 'FFE8F0E8' } };
    const ex = ws.addRow(example);
    ex.font = { italic: true, color: { argb: 'FF888888' } };
    titles.forEach((_, i) => (ws.getColumn(i + 1).width = 22));
  };
  head(students, Object.values(STUDENT_COLS), [`${EXAMPLE_PREFIX} أحمد محمد`, 'ذكر', '2014-03-15', halaqatNames[0] ?? null, 'محمد علي', '0912345678', 'أب']);
  head(teachers, Object.values(TEACHER_COLS), [`${EXAMPLE_PREFIX} عمر خالد`, '0923456789', halaqatNames[0] ?? null]);

  for (let r = 2; r <= LAST; r++) {
    students.getCell(r, 2).dataValidation = { type: 'list', allowBlank: true, formulae: ['"ذكر,أنثى"'] };
    students.getCell(r, 7).dataValidation = { type: 'list', allowBlank: true, formulae: ['"أب,أم,آخر"'] };
    if (halaqaList) {
      students.getCell(r, 4).dataValidation = { type: 'list', allowBlank: true, formulae: halaqaList };
      teachers.getCell(r, 3).dataValidation = { type: 'list', allowBlank: true, formulae: halaqaList };
    }
  }
  HELP.forEach((line, i) => {
    const c = help.getCell(i + 1, 1);
    c.value = line;
    if (i === 0) c.font = { bold: true, size: 14 };
  });
  help.getColumn(1).width = 110;
  return Buffer.from(await wb.xlsx.writeBuffer());
}
