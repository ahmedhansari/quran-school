export type Channel = 'whatsapp';
export const CHANNELS: readonly Channel[] = ['whatsapp'];
export type OutboundMessage = { to: string; channel: Channel; template: string; params: Record<string, string> };

/** One delivery channel. `send` resolves when the provider accepted the message and throws when it did not. */
export interface MessageProvider {
  send(message: OutboundMessage): Promise<void>;
}

/** Used when no provider is configured: every send fails visibly instead of pretending to deliver. */
export class UnconfiguredProvider implements MessageProvider {
  async send(): Promise<void> {
    throw new Error('PROVIDER_NOT_CONFIGURED');
  }
}
