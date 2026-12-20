import { Injectable } from '@nestjs/common';
import argon2 from 'argon2';
import { AppError } from '../../common/errors/app-error.js';
import { normalizePhone } from '../../common/phone.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { AuthService } from './auth.service.js';
import type { SetupCodeRedeemDto } from './dto.js';

const CODE_TTL_DAYS = 7;

/** One-time codes a school admin hands over so a member can set a (new) password. */
@Injectable()
export class SetupCodesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
  ) {}

  async issue(schoolId: string, adminId: string, userId: string) {
    const code = AuthService.newLinkCode();
    const expires_at = new Date(Date.now() + CODE_TTL_DAYS * 86_400_000);
    await this.prisma.withSchool(schoolId, async (tx) => {
      const member = await tx.membership.findFirst({ where: { user_id: userId, school_id: schoolId } });
      if (!member) throw new AppError(404, 'NOT_FOUND', 'Member not found');
      await tx.setupCode.updateMany({ where: { user_id: userId, used_at: null }, data: { used_at: new Date() } });
      await tx.setupCode.create({
        data: { school_id: schoolId, user_id: userId, code_hash: AuthService.hashCode(code), created_by: adminId, expires_at },
      });
    });
    return { code, expires_at };
  }

  async redeem(dto: SetupCodeRedeemDto, deviceId: string) {
    const invalid = () => new AppError(404, 'INVALID_SETUP_CODE', 'Invalid or expired code');
    const phone = normalizePhone(dto.phone);
    if (!phone) throw invalid();
    await this.auth.assertNotLocked(phone);

    const [row] = await this.prisma.client.$queryRaw<
      { id: string; school_id: string; user_id: string; expires_at: Date; used_at: Date | null }[]
    >`SELECT * FROM auth_find_setup_code(${AuthService.hashCode(dto.code)})`;
    if (!row || row.used_at || row.expires_at < new Date()) throw invalid();
    const user = await this.prisma.client.user.findUnique({ where: { id: row.user_id } });
    if (!user || user.phone !== phone) {
      await this.auth.recordFailure(phone);
      throw invalid();
    }

    const password_hash = await argon2.hash(dto.password, { type: argon2.argon2id });
    await this.prisma.withSchool(row.school_id, async (tx) => {
      // Claim first: of two simultaneous redemptions only one gets count === 1.
      const claimed = await tx.setupCode.updateMany({ where: { id: row.id, used_at: null }, data: { used_at: new Date() } });
      if (claimed.count !== 1) throw invalid();
      await tx.user.update({ where: { id: user.id }, data: { password_hash } });
    });
    await this.auth.revokeAll(user.id);
    return this.auth.session(user.id, deviceId);
  }
}
