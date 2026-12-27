export function ensurePlatformAdmin(
  pool: { query(sql: string, params?: unknown[]): Promise<{ rows: Array<Record<string, any>> }> },
  user: { phone: string; name?: string; password?: string },
  normalize?: (phone: string) => string | null,
): Promise<'created' | 'promoted' | 'unchanged'>;
