const ARABIC_INDIC = '٠١٢٣٤٥٦٧٨٩';
const EXT_ARABIC_INDIC = '۰۱۲۳۴۵۶۷۸۹';

/**
 * Normalises a phone number to E.164 (Libya by default): "0912345678" and "٠٩١٢٣٤٥٦٧٨"
 * both become "+218912345678". Returns null if it cannot be a phone number.
 */
export function normalizePhone(input: unknown): string | null {
  if (typeof input !== 'string') return null;
  let s = input.split('')
    .map((c) => {
      const a = ARABIC_INDIC.indexOf(c);
      if (a >= 0) return String(a);
      const b = EXT_ARABIC_INDIC.indexOf(c);
      return b >= 0 ? String(b) : c;
    })
    .join('')
    .replace(/[\s\-().]/g, '');
  if (s.startsWith('00')) s = `+${s.slice(2)}`;
  else if (s.startsWith('0')) s = `+218${s.slice(1)}`;
  else if (/^\d/.test(s)) s = `+${s}`;
  return /^\+[1-9]\d{7,14}$/.test(s) ? s : null;
}
