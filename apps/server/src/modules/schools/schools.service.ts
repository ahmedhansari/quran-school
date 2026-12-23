import { Injectable } from '@nestjs/common';
import { randomUUID } from 'node:crypto';
import { AppError } from '../../common/errors/app-error.js';
import { normalizePhone } from '../../common/phone.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';
import { AuthService } from '../auth/auth.service.js';
import { unusablePasswordHash } from '../auth/password.js';
import type { Tx } from '../../common/prisma/prisma.service.js';
import type { CreateSchoolDto, UpdateSchoolDto } from './dto.js';

const SETUP_CODE_TTL_DAYS = 7;
const view = (s: {
  id: string; name: string; organization_id: string | null; timezone: string; status: string;
  study_days: number[]; weekly_summary_day: number; mushaf_edition_id: string; logo_key?: string | null;
}) => ({
  id: s.id,
  name: s.name,
  organization_id: s.organization_id,
  timezone: s.timezone,
  status: s.status,
  study_days: s.study_days,
  weekly_summary_day: s.weekly_summary_day,
  mushaf_edition_id: s.mushaf_edition_id,
  has_logo: !!s.logo_key,
});

/** The seeded Libyan Qalun mushaf (mushaf/seed.ts). */
const DEFAULT_EDITION = 'qalun-libya';

@Injectable()
export class SchoolsService {
  constructor(private readonly prisma: PrismaService) {}

  async create(dto: CreateSchoolDto, createdBy: string) {
    const phone = normalizePhone(dto.admin.phone);
    if (!phone) throw new AppError(422, 'VALIDATION_FAILED', 'Invalid phone number', [{ field: 'admin.phone', issue: 'invalid phone' }]);
    if (dto.organization_id) {
      const org = await this.prisma.client.organization.findUnique({ where: { id: dto.organization_id } });
      if (!org) throw new AppError(404, 'NOT_FOUND', 'Organization not found');
    }
    const edition = await this.prisma.client.mushafEdition.findUnique({ where: { code: dto.mushaf_edition ?? DEFAULT_EDITION } });
    if (!edition) throw new AppError(422, 'VALIDATION_FAILED', 'Unknown mushaf edition', [{ field: 'mushaf_edition', issue: 'unknown' }]);

    const schoolId = randomUUID();
    let setupCode: string | null = null;
    const school = await this.prisma.withSchool(schoolId, async (tx) => {
      const created = await tx.school.create({
        data: { id: schoolId, name: dto.name, organization_id: dto.organization_id ?? null, mushaf_edition_id: edition.id },
      });
      let user = await tx.user.findUnique({ where: { phone } });
      if (!user) {
        // Unusable random password; the admin sets a real one with the setup code.
        const password_hash = await unusablePasswordHash();
        user = await tx.user.create({ data: { phone, display_name: dto.admin.display_name, password_hash } });
        setupCode = AuthService.newLinkCode();
        await tx.setupCode.create({
          data: {
            school_id: schoolId,
            user_id: user.id,
            code_hash: AuthService.hashCode(setupCode),
            created_by: createdBy,
            expires_at: new Date(Date.now() + SETUP_CODE_TTL_DAYS * 86_400_000),
          },
        });
      }
      // An existing account keeps its password: no reset is ever issued for someone else's login.
      await tx.membership.create({ data: { user_id: user.id, school_id: schoolId, role: 'school_admin' } });
      return created;
    });
    return { school: view(school), admin_setup_code: setupCode };
  }

  async get(id: string, user: AuthUser) {
    this.access(id, user);
    return this.prisma.withSchool(id, async (tx) => {
      const school = await tx.school.findUnique({ where: { id } });
      if (!school) throw new AppError(404, 'NOT_FOUND', 'School not found');
      return view(school);
    });
  }

  async update(id: string, dto: UpdateSchoolDto, user: AuthUser) {
    if (this.access(id, user) !== 'admin') throw new AppError(403, 'FORBIDDEN', 'Your role does not allow this action');
    return this.prisma.withSchool(id, async (tx) => {
      const found = await tx.school.findUnique({ where: { id } });
      if (!found) throw new AppError(404, 'NOT_FOUND', 'School not found');
      return view(await tx.school.update({ where: { id }, data: dto }));
    });
  }

  async setMushafEdition(id: string, code: string) {
    const edition = await this.prisma.client.mushafEdition.findUnique({ where: { code } });
    if (!edition) throw new AppError(422, 'VALIDATION_FAILED', 'Unknown mushaf edition', [{ field: 'mushaf_edition', issue: 'unknown' }]);
    return this.prisma.withSchool(id, async (tx) => {
      const school = await tx.school.findUnique({ where: { id } });
      if (!school) throw new AppError(404, 'NOT_FOUND', 'School not found');
      if (school.riwayah_locked_at) throw new AppError(409, 'RIWAYAH_LOCKED', 'The riwayah is locked after the first recitation');
      return view(await tx.school.update({ where: { id }, data: { mushaf_edition_id: edition.id } }));
    });
  }

  /** Called by the recitation module on the first recorded recitation; idempotent. */
  static lockRiwayah(tx: Tx, schoolId: string) {
    return tx.school.updateMany({ where: { id: schoolId, riwayah_locked_at: null }, data: { riwayah_locked_at: new Date() } });
  }

  /** Not a member => 404 (never reveal that a school exists). */
  private access(id: string, user: AuthUser): 'admin' | 'member' {
    if (user.isPlatformAdmin) return 'admin';
    const roles = user.memberships.filter((m) => m.school_id === id).map((m) => m.role);
    if (!roles.length) throw new AppError(404, 'NOT_FOUND', 'School not found');
    return roles.includes('school_admin') ? 'admin' : 'member';
  }
}
