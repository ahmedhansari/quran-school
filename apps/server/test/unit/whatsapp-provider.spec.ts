import { describe, expect, it, vi } from 'vitest';
import { WhatsAppProvider } from '../../src/modules/external-notifications/whatsapp-provider.js';

describe('WhatsApp provider (FR-053b)', () => {
  const message = { to: '+218911234567', channel: 'whatsapp' as const, template: 'absence', params: { student_name: 'Ali', date: '2026-12-23' } };

  it('sends an approved template with the key in the header only', async () => {
    const fetchFn = vi.fn().mockResolvedValue({ ok: true, status: 200 });
    await new WhatsAppProvider('secret-token', '12345', fetchFn as never).send(message);
    const [url, init] = fetchFn.mock.calls[0]!;
    expect(url).toBe('https://graph.facebook.com/v21.0/12345/messages');
    expect(init.headers.Authorization).toBe('Bearer secret-token');
    const body = JSON.parse(init.body);
    expect(body).toMatchObject({ messaging_product: 'whatsapp', to: '218911234567', type: 'template', template: { name: 'absence_notice', language: { code: 'ar' } } });
    expect(body.template.components[0].parameters).toEqual([{ type: 'text', text: 'Ali' }, { type: 'text', text: '2026-12-23' }]);
    expect(init.body).not.toContain('secret-token');
  });

  it('fails when the provider refuses, so the message is retried', async () => {
    const fetchFn = vi.fn().mockResolvedValue({ ok: false, status: 429 });
    await expect(new WhatsAppProvider('t', '1', fetchFn as never).send(message)).rejects.toThrow('WhatsApp 429');
  });

  it('is absent without both environment keys', () => {
    delete process.env.WHATSAPP_TOKEN;
    expect(WhatsAppProvider.fromEnv()).toBeNull();
  });
});
