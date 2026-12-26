import { describe, expect, it, vi } from 'vitest';
import { configureApp } from './app.setup.js';

const fake = () => ({ useBodyParser: vi.fn(), set: vi.fn() });

describe('configureApp behind a hosting proxy', () => {
  it('trusts the first proxy only when told to, so the rate limit sees each person\'s own address', () => {
    const on = fake();
    configureApp(on as never, { TRUST_PROXY: '1' });
    expect(on.set).toHaveBeenCalledWith('trust proxy', 1);
    const off = fake();
    configureApp(off as never, {});
    expect(off.set).not.toHaveBeenCalled();
  });

  it('refuses a value that is not a number of proxies (a typo must not trust every address)', () => {
    expect(() => configureApp(fake() as never, { TRUST_PROXY: 'true' })).toThrow('TRUST_PROXY');
  });
});
