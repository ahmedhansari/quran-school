import { Injectable } from '@nestjs/common';
import argon2 from 'argon2';
import { createHash, randomBytes } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { normalizePhone } from '../../common/phone.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { TokenService, sha256 } from './token.service.js';

const MAX_FAILURES = 5;
const WINDOW_MS = 15 * 60_000;
// Verified against when the phone is unknown, so timing does not reveal which phones exist.
const DUMMY_HASH = await argon2.hash('dummy-password', { type: argon2.argon2id });

export interface MembershipView {
  school_id: string;
  school_name: string;
  role: string;
}

@Injectable()
export class AuthService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly tokens: TokenService,
  ) {}

  async login(phoneInput: string, password: string, deviceId: string, ip?: string) {
    const invalid = () => new AppError(401, 'UNAUTHENTICATED', 'Invalid phone or password');
    const phone = normalizePhone(phoneInput);
    if (!phone) throw invalid();

    await this.assertNotLocked(phone);

    const user = await this.prisma.client.user.findUnique({ where: { phone } });
    const ok = await argon2.verify(user?.password_hash ?? DUMMY_HASH, password).catch(() => false);
    if (!user || !ok) {
      await this.recordFailure(phone, ip);
      throw invalid();
    }
    await this.prisma.client.loginAttempt.deleteMany({ where: { phone, success: false } });
    // Only the owner knows the password, so this is the person taking the device back.
    await this.prisma.client.revokedDevice.deleteMany({ where: { user_id: user.id, device_id: deviceId } });
    return this.session(user.id, deviceId);
  }

  /** 5 failures within 15 minutes lock the phone, even for the right password. */
  async assertNotLocked(phone: string) {
    const failures = await this.prisma.client.loginAttempt.count({
      where: { phone, success: false, at: { gt: new Date(Date.now() - WINDOW_MS) } },
    });
    if (failures >= MAX_FAILURES) {
      throw new AppError(429, 'RATE_LIMITED', 'Too many failed attempts. Try again in 15 minutes.');
    }
  }

  recordFailure(phone: string, ip?: string) {
    return this.prisma.client.loginAttempt.create({ data: { phone, success: false, ip: ip ?? null } });
  }

  async refresh(token: string, deviceId: string) {
    const invalid = () => new AppError(401, 'UNAUTHENTICATED', 'Invalid refresh token');
    const row = await this.prisma.client.refreshToken.findFirst({ where: { token_hash: sha256(token) } });
    if (!row) throw invalid();
    if (row.revoked_at) {
      // A rotated token came back: assume theft and end every session of this user.
      await this.revokeAll(row.user_id);
      throw invalid();
    }
    if (row.expires_at < new Date()) throw invalid();
    // Both where the session started and where it is being renewed from.
    await this.assertDeviceActive(row.user_id, row.device_id, deviceId);
    const claimed = await this.prisma.client.refreshToken.updateMany({
      where: { id: row.id, revoked_at: null },
      data: { revoked_at: new Date() },
    });
    if (claimed.count !== 1) {
      await this.revokeAll(row.user_id);
      throw invalid();
    }
    return { ...(await this.tokens.issue(row.user_id, deviceId, row.family_id)) };
  }

  async setPushToken(userId: string, deviceId: string, token: string) {
    await this.assertDeviceActive(userId, deviceId);
    await this.prisma.client.$transaction([
      // One address per device, and a phone handed to someone else stops receiving the previous person's messages.
      this.prisma.client.pushToken.deleteMany({ where: { OR: [{ token }, { user_id: userId, device_id: deviceId }] } }),
      this.prisma.client.pushToken.create({ data: { token, user_id: userId, device_id: deviceId } }),
    ]);
  }

  async logout(token: string) {
    const session = await this.prisma.client.refreshToken.findFirst({ where: { token_hash: sha256(token) } });
    if (session) await this.prisma.client.pushToken.deleteMany({ where: { user_id: session.user_id, device_id: session.device_id } });
    await this.prisma.client.refreshToken.updateMany({
      where: { token_hash: sha256(token), revoked_at: null },
      data: { revoked_at: new Date() },
    });
  }

  /** NFR-013: a withdrawn device is told so, and wipes its local data. */
  async assertDeviceActive(userId: string, ...deviceIds: (string | undefined)[]) {
    const ids = deviceIds.filter((d): d is string => typeof d === 'string' && d !== '');
    if (ids.length && (await this.prisma.client.revokedDevice.findFirst({ where: { user_id: userId, device_id: { in: ids } } }))) {
      throw new AppError(401, 'DEVICE_REVOKED', 'This device was withdrawn');
    }
  }

  async revokeAll(userId: string) {
    await this.prisma.client.pushToken.deleteMany({ where: { user_id: userId } });
    return this.prisma.client.refreshToken.updateMany({ where: { user_id: userId, revoked_at: null }, data: { revoked_at: new Date() } });
  }

  async memberships(userId: string): Promise<MembershipView[]> {
    return this.prisma.client.$queryRaw<MembershipView[]>`
      SELECT school_id::text, school_name, role::text FROM auth_memberships(${userId}::uuid) ORDER BY school_name, role`;
  }

  async session(userId: string, deviceId: string) {
    const user = await this.prisma.client.user.findUniqueOrThrow({ where: { id: userId } });
    const tokens = await this.tokens.issue(userId, deviceId);
    return { ...tokens, user: publicUser(user), memberships: await this.memberships(userId), organizations: await this.organizations(userId) };
  }

  /** The organisations this person supervises, so the app can offer the statistics screen. */
  async organizations(userId: string) {
    const rows = await this.prisma.client.orgMembership.findMany({ where: { user_id: userId }, include: { organization: { select: { name: true } } } });
    return rows.map((o) => ({ id: o.organization_id, name: o.organization.name })).sort((a, b) => a.name.localeCompare(b.name, 'ar') || a.id.localeCompare(b.id));
  }

  /** Short, human-friendly code like K7QM-2XPA (no look-alike characters). */
  static newLinkCode(): string {
    const alphabet = 'ABCDEFGHJKLMNPQRSTUVWXYZ23456789';
    const pick = () => [...randomBytes(4)].map((b) => alphabet[b % alphabet.length]).join('');
    return `${pick()}-${pick()}`;
  }

  static hashCode(code: string): string {
    return createHash('sha256').update(code.trim().toUpperCase()).digest('hex');
  }
}

export const publicUser = (u: { id: string; phone: string; display_name: string; locale: string; is_platform_admin: boolean }) => ({
  id: u.id,
  phone: u.phone,
  display_name: u.display_name,
  locale: u.locale,
  is_platform_admin: u.is_platform_admin,
});
