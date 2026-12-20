/** The import template contract. Headers are matched by text, so people may reorder or drop optional columns. */
export const SHEET_STUDENTS = 'الطلاب';
export const SHEET_TEACHERS = 'المعلمون';
export const SHEET_HELP = 'تعليمات';
export const SHEET_LISTS = 'قوائم';

export const STUDENT_COLS = {
  name: 'اسم الطالب',
  gender: 'الجنس',
  birth: 'تاريخ الميلاد',
  halaqa: 'الحلقة',
  guardianName: 'اسم ولي الأمر',
  guardianPhone: 'هاتف ولي الأمر',
  relation: 'صلة القرابة',
} as const;
export const TEACHER_COLS = { name: 'اسم المعلم', phone: 'هاتف المعلم', halaqa: 'الحلقة' } as const;

export const REQUIRED_STUDENT_COLS = [STUDENT_COLS.name, STUDENT_COLS.gender];
export const REQUIRED_TEACHER_COLS = [TEACHER_COLS.name, TEACHER_COLS.phone];

export const GENDER_WORDS: Record<string, 'm' | 'f'> = {
  ذكر: 'm', ولد: 'm', m: 'm', male: 'm', م: 'm',
  أنثى: 'f', انثى: 'f', بنت: 'f', f: 'f', female: 'f', ف: 'f',
};
export const RELATION_WORDS: Record<string, 'father' | 'mother' | 'other'> = {
  أب: 'father', اب: 'father', والد: 'father', father: 'father',
  أم: 'mother', ام: 'mother', والدة: 'mother', mother: 'mother',
  آخر: 'other', اخر: 'other', other: 'other',
};
export const EXAMPLE_PREFIX = 'مثال:';
export const MAX_ROWS = 5000;
export const MAX_ERRORS_SHOWN = 1000;
