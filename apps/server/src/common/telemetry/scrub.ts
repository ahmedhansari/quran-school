const PHONE = /\+?\d[\d\s-]{8,}\d/g;
const CODE = /\b[A-Z0-9]{4}-[A-Z0-9]{4}\b/g;
const redact = (s: string) => s.replace(PHONE, '[phone]').replace(CODE, '[code]');

/** Strips personal data from a Sentry event (constitution: no PII in reports). Pure; used as beforeSend. */
export function scrubEvent<T extends Record<string, any>>(event: T): T {
  const e: any = event;
  if (e.user) e.user = e.user.id ? { id: e.user.id } : undefined;
  if (e.request) {
    delete e.request.data;
    delete e.request.cookies;
    delete e.request.query_string;
    if (typeof e.request.url === 'string') e.request.url = redact(e.request.url.split('?')[0]);
    if (e.request.headers) {
      for (const h of Object.keys(e.request.headers)) {
        if (!['user-agent', 'content-type', 'x-app-version'].includes(h.toLowerCase())) delete e.request.headers[h];
      }
    }
  }
  if (typeof e.message === 'string') e.message = redact(e.message);
  for (const v of e.exception?.values ?? []) if (typeof v.value === 'string') v.value = redact(v.value);
  for (const b of e.breadcrumbs ?? []) {
    delete b.data;
    if (typeof b.message === 'string') b.message = redact(b.message);
  }
  delete e.extra;
  delete e.contexts?.request;
  return event;
}
