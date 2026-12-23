import { Inject, Injectable, Logger } from '@nestjs/common';
import { createSign } from 'node:crypto';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { ServiceAccount } from './fcm-account.js';
import { pushText } from './push-text.js';

export type PushMessage = { user_id: string; kind: string; data: Record<string, unknown> };

export const FCM_ACCOUNT = Symbol('FCM_ACCOUNT');
export const FCM_FETCH = Symbol('FCM_FETCH');

const TOKEN_URL = 'https://oauth2.googleapis.com/token';
const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';
const TIMEOUT_MS = 5000;
const PARALLEL = 10;

/**
 * Delivery to phones over Firebase Cloud Messaging (HTTP v1). The in-app inbox is always written first, so a
 * failure here loses nothing and is never passed to the caller. Without a service account nothing is sent.
 */
@Injectable()
export class PushSender {
  private readonly log = new Logger(PushSender.name);
  private access: { token: string; until: number } | null = null;

  constructor(
    private readonly prisma: PrismaService,
    @Inject(FCM_ACCOUNT) private readonly account: ServiceAccount | null,
    @Inject(FCM_FETCH) private readonly fetch: typeof globalThis.fetch,
  ) {}

  async send(messages: PushMessage[]): Promise<void> {
    if (!this.account || !messages.length) return;
    try {
      const devices = await this.prisma.client.pushToken.findMany({ where: { user_id: { in: [...new Set(messages.map((m) => m.user_id))] } } });
      const jobs = messages.flatMap((m) => devices.filter((d) => d.user_id === m.user_id).map((d) => ({ message: m, token: d.token })));
      if (!jobs.length) return;
      const access = await this.accessToken();
      for (let i = 0; i < jobs.length; i += PARALLEL) {
        await Promise.all(jobs.slice(i, i + PARALLEL).map((j) => this.one(access, j.token, j.message)));
      }
    } catch (e) {
      this.log.warn(`push not sent: ${(e as Error).message}`);
    }
  }

  private async one(access: string, token: string, message: PushMessage) {
    try {
      const res = await this.fetch(`https://fcm.googleapis.com/v1/projects/${this.account!.project_id}/messages:send`, {
        method: 'POST',
        headers: { Authorization: `Bearer ${access}`, 'Content-Type': 'application/json' },
        body: JSON.stringify({ message: { token, notification: pushText(message.kind, message.data), data: { kind: message.kind } } }),
        signal: AbortSignal.timeout(TIMEOUT_MS),
      });
      if (res.ok) return;
      const text = await res.text();
      // The app was removed from that phone: its address is dead.
      if (res.status === 404 && text.includes('UNREGISTERED')) await this.prisma.client.pushToken.deleteMany({ where: { token } });
      else this.log.warn(`push refused with status ${res.status}`);
    } catch (e) {
      this.log.warn(`push not sent: ${(e as Error).message}`);
    }
  }

  /** OAuth2 access token from the service account's signed assertion, reused until shortly before it ends. */
  private async accessToken() {
    if (this.access && this.access.until > Date.now()) return this.access.token;
    const now = Math.floor(Date.now() / 1000);
    const part = (o: object) => Buffer.from(JSON.stringify(o)).toString('base64url');
    const unsigned = `${part({ alg: 'RS256', typ: 'JWT' })}.${part({ iss: this.account!.client_email, scope: SCOPE, aud: TOKEN_URL, iat: now, exp: now + 3600 })}`;
    const signature = createSign('RSA-SHA256').update(unsigned).sign(this.account!.private_key, 'base64url');
    const res = await this.fetch(TOKEN_URL, {
      method: 'POST',
      headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
      body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${unsigned}.${signature}` }).toString(),
      signal: AbortSignal.timeout(TIMEOUT_MS),
    });
    if (!res.ok) throw new Error(`Google refused the service account with status ${res.status}`);
    const body = (await res.json()) as { access_token: string; expires_in: number };
    this.access = { token: body.access_token, until: Date.now() + (body.expires_in - 60) * 1000 };
    return this.access.token;
  }
}
