import { describe, expect, it, vi } from 'vitest';
import { scrubEvent } from '../../src/common/telemetry/scrub.js';
import { AllExceptionsFilter } from '../../src/common/errors/all-exceptions.filter.js';
import { AppError } from '../../src/common/errors/app-error.js';
import * as reporter from '../../src/common/telemetry/report.js';

describe('Sentry scrubbing (no personal data leaves the server)', () => {
  const dirty: any = {
    user: { id: 'u1', ip_address: '1.2.3.4', username: 'x' },
    request: {
      url: 'https://api.example/api/v1/auth/login?phone=%2B218911111111',
      query_string: 'phone=%2B218911111111',
      data: { phone: '+218911111111', password: 'secret' },
      cookies: { s: 'v' },
      headers: { authorization: 'Bearer abc', 'x-school-id': 'sch', cookie: 'a=b', 'user-agent': 'ua' },
    },
    message: 'failed for +218911111111 code ABCD-1234',
    exception: { values: [{ value: 'bad phone +218922222222' }] },
    breadcrumbs: [{ message: 'x', data: { phone: '+218911111111' } }],
    extra: { body: { a: 1 } },
  };

  it('removes user, body, cookies, query, auth headers, breadcrumb data and phone numbers', () => {
    const e: any = scrubEvent(structuredClone(dirty));
    expect(e.user).toEqual({ id: 'u1' });
    expect(e.request.data).toBeUndefined();
    expect(e.request.cookies).toBeUndefined();
    expect(e.request.query_string).toBeUndefined();
    expect(e.request.url).not.toContain('218911111111');
    expect(e.request.headers.authorization).toBeUndefined();
    expect(e.request.headers.cookie).toBeUndefined();
    expect(JSON.stringify(e)).not.toMatch(/218911111111|218922222222|secret|Bearer/);
    expect(e.breadcrumbs[0].data).toBeUndefined();
    expect(e.extra).toBeUndefined();
  });
});

describe('AllExceptionsFilter reporting', () => {
  const host = () => {
    const res: any = { status: vi.fn().mockReturnThis(), json: vi.fn() };
    return { res, host: { switchToHttp: () => ({ getResponse: () => res }) } as any };
  };

  it('reports unexpected errors only', () => {
    const spy = vi.spyOn(reporter, 'reportError').mockImplementation(() => {});
    const f = new AllExceptionsFilter();
    f.catch(new Error('boom'), host().host);
    expect(spy).toHaveBeenCalledTimes(1);
    spy.mockClear();
    f.catch(new AppError(404, 'NOT_FOUND', 'x'), host().host);
    expect(spy).not.toHaveBeenCalled();
  });
});
