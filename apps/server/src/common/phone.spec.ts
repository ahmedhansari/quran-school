import { describe, expect, it } from 'vitest';
import { normalizePhone } from './phone.js';

describe('normalizePhone', () => {
  it.each([
    ['0912345678', '+218912345678'],
    ['+218 91 234 5678', '+218912345678'],
    ['218912345678', '+218912345678'],
    ['00218912345678', '+218912345678'],
    ['٠٩١٢٣٤٥٦٧٨', '+218912345678'],
    ['091-234-5678', '+218912345678'],
  ])('%s -> %s', (input, expected) => expect(normalizePhone(input)).toBe(expected));

  it.each(['', 'abc', '12', '+0123456789', null, undefined, 42])('rejects %s', (x) =>
    expect(normalizePhone(x)).toBeNull(),
  );
});
