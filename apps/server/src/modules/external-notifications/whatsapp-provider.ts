import type { MessageProvider, OutboundMessage } from './message-provider.js';

const API = 'https://graph.facebook.com/v21.0';
const TIMEOUT_MS = 8000;
/** The approved template names are set by the operator: Meta must approve each one before it can be used. */
const templateName = (t: string) => process.env[`WHATSAPP_TEMPLATE_${t.toUpperCase()}`] ?? `${t}_notice`;

/** WhatsApp Business Cloud API. The keys come from the server's environment only, never from the app (FR-053b). */
export class WhatsAppProvider implements MessageProvider {
  constructor(
    private readonly token: string,
    private readonly phoneNumberId: string,
    private readonly fetchFn: typeof globalThis.fetch = globalThis.fetch,
  ) {}

  static fromEnv(): WhatsAppProvider | null {
    const { WHATSAPP_TOKEN: token, WHATSAPP_PHONE_NUMBER_ID: id } = process.env;
    return token && id ? new WhatsAppProvider(token, id) : null;
  }

  async send(m: OutboundMessage): Promise<void> {
    const res = await this.fetchFn(`${API}/${this.phoneNumberId}/messages`, {
      method: 'POST',
      headers: { Authorization: `Bearer ${this.token}`, 'Content-Type': 'application/json' },
      signal: AbortSignal.timeout(TIMEOUT_MS),
      body: JSON.stringify({
        messaging_product: 'whatsapp',
        to: m.to.replace(/^\+/, ''),
        type: 'template',
        template: {
          name: templateName(m.template),
          language: { code: 'ar' },
          components: [{ type: 'body', parameters: Object.values(m.params).map((text) => ({ type: 'text', text })) }],
        },
      }),
    });
    if (!res.ok) throw new Error(`WhatsApp ${res.status}`);
  }
}
