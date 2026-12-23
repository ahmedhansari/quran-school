const text = (v: unknown) => (typeof v === 'string' ? v : '');

/** What the phone shows. Kept short: it can be read on a locked screen. */
export function pushText(kind: string, data: Record<string, unknown>): { title: string; body: string } {
  const name = text(data.student_name);
  if (kind === 'absence') return { title: 'غياب', body: `سُجّل غياب ${name} يوم ${text(data.date)}`.trim() };
  return { title: kind === 'weekly' ? 'الملخص الأسبوعي' : 'الملخص اليومي', body: name ? `ملخص ${name} جاهز في التطبيق` : 'ملخص جديد في التطبيق' };
}
