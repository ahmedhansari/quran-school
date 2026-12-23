import { Injectable } from '@nestjs/common';

export type PushMessage = { user_id: string; kind: string; data: Record<string, unknown> };

/**
 * Delivery to phones. The in-app inbox is always written first; Firebase Cloud Messaging plugs in here once the
 * project has a Firebase account and its credentials are set in the environment. Until then nothing is sent.
 */
@Injectable()
export class PushSender {
  async send(_messages: PushMessage[]): Promise<void> {}
}
