import { Injectable } from '@nestjs/common';
import argon2 from 'argon2';
import { AppError } from '../../common/errors/app-error.js';
import { normalizePhone } from '../../common/phone.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { AuthService } from './auth.service.js';
import type { CreateLinkCodeDto, RedeemDto } from './dto.js';

const CODE_TTL_DAYS = 30;

@Injectable()
export class LinkCodesService {
  constructor(
    private readonly prisma: PrismaService,
    private readonly auth: AuthService,
  ) {}

  async create(schoolId: string, dto: CreateLinkCodeDto) {
    const phone = normalizePhone(dto.guardian_phone);
    if (!phone) throw new AppError(422, 'VALIDATION_FAILED', 'Invalid phone number', [{ field: 'guardian_phone', issue: 'invalid phone' }]);
    const studentIds = [...new Set(dto.student_ids)];
    const code = AuthService.newLinkCode();
    const expires_at = new Date(Date.now() + CODE_TTL_DAYS * 86_400_000);
    await this.prisma.withSchool(schoolId, async (tx) => {
      // RLS hides other schools' students, so a foreign id simply is not found.
      const found = await tx.student.count({ where: { id: { in: studentIds } } });
      if (found !== studentIds.length) throw new AppError(404, 'NOT_FOUND', 'Student not found');
      await tx.linkCode.create({
        data: { school_id: schoolId, code_hash: AuthService.hashCode(code), guardian_phone: phone, student_ids: studentIds, expires_at },
      });
    });
    return { code, expires_at, guardian_phone: phone };
  }

  async redeem(dto: RedeemDto, deviceId: string) {
    const invalid = () => new AppError(404, 'INVALID_LINK_CODE', 'Invalid or expired code');
    const phone = normalizePhone(dto.phone);
    if (!phone) throw invalid();
    await this.auth.assertNotLocked(phone);

    const [row] = await this.prisma.client.$queryRaw<
      { id: string; school_id: string; guardian_phone: string; student_ids: string[]; expires_at: Date; used_at: Date | null }[]
    >`SELECT * FROM auth_find_link_code(${AuthService.hashCode(dto.code)})`;
    if (!row || row.used_at || row.expires_at < new Date() || row.guardian_phone !== phone) throw invalid();

    let userId: string;
    try {
      userId = await this.prisma.withSchool(row.school_id, async (tx) => {
        // Claim first: of two simultaneous redemptions only one gets count === 1.
        const claimed = await tx.linkCode.updateMany({ where: { id: row.id, used_at: null }, data: { used_at: new Date() } });
        if (claimed.count !== 1) throw invalid();

        let user = await tx.user.findUnique({ where: { phone } });
        if (user) {
          if (!(await argon2.verify(user.password_hash, dto.password).catch(() => false))) {
            throw new AppError(401, 'UNAUTHENTICATED', 'Invalid phone or password');
          }
        } else {
          user = await tx.user.create({
            data: { phone, display_name: dto.display_name, password_hash: await argon2.hash(dto.password, { type: argon2.argon2id }) },
          });
        }
        await tx.membership.upsert({
          where: { user_id_school_id_role: { user_id: user.id, school_id: row.school_id, role: 'guardian' } },
          create: { user_id: user.id, school_id: row.school_id, role: 'guardian' },
          update: {},
        });
        const students = await tx.student.findMany({ where: { id: { in: row.student_ids } }, select: { id: true } });
        await tx.guardianLink.createMany({
          data: students.map((s) => ({ guardian_user_id: user.id, student_id: s.id, school_id: row.school_id })),
          skipDuplicates: true,
        });
        return user.id;
      });
    } catch (e) {
      if (e instanceof AppError && e.getStatus() === 401) await this.auth.recordFailure(phone);
      throw e;
    }
    return this.auth.session(userId, deviceId);
  }
}
