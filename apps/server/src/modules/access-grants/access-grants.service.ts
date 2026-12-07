import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';

type GrantRow = { id: string; membership_id: string; scope_type: string; scope_id: string | null; granted_at: Date; revoked_at: Date | null };

const view = (g: GrantRow, userId: string) => ({
  id: g.id,
  user_id: userId,
  scope_type: g.scope_type,
  scope_id: g.scope_id,
  granted_at: g.granted_at,
  revoked_at: g.revoked_at,
});

/** The delegated, read-only access a school admin gives a supervisor over a school, section or halaqa. */
@Injectable()
export class AccessGrantsService {
  constructor(private readonly prisma: PrismaService) {}

  create(schoolId: string, adminId: string, dto: { user_id: string; scope_type: 'school' | 'section' | 'halaqa'; scope_id?: string }) {
    const bad = (field: string, issue: string) => new AppError(422, 'VALIDATION_FAILED', 'Invalid scope', [{ field, issue }]);
    if (dto.scope_type === 'school' && dto.scope_id) throw bad('scope_id', 'must be empty for a school-wide grant');
    if (dto.scope_type !== 'school' && !dto.scope_id) throw bad('scope_id', 'required for this scope');
    return this.prisma.withSchool(schoolId, async (tx) => {
      const m = await tx.membership.findFirst({ where: { user_id: dto.user_id, school_id: schoolId, role: 'supervisor', status: 'active' } });
      if (!m) throw new AppError(404, 'NOT_FOUND', 'Supervisor not found');
      if (dto.scope_type === 'section' && !(await tx.section.findUnique({ where: { id: dto.scope_id } }))) {
        throw new AppError(404, 'NOT_FOUND', 'Section not found');
      }
      if (dto.scope_type === 'halaqa' && !(await tx.halaqa.findUnique({ where: { id: dto.scope_id } }))) {
        throw new AppError(404, 'NOT_FOUND', 'Halaqa not found');
      }
      const scope_id = dto.scope_id ?? null;
      if (await tx.accessGrant.findFirst({ where: { membership_id: m.id, scope_type: dto.scope_type, scope_id, revoked_at: null } })) {
        throw new AppError(409, 'ALREADY_GRANTED', 'This access is already granted');
      }
      const g = await tx.accessGrant.create({
        data: { school_id: schoolId, membership_id: m.id, scope_type: dto.scope_type, scope_id, granted_by: adminId },
      });
      return view(g, dto.user_id);
    });
  }

  list(schoolId: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const grants = await tx.accessGrant.findMany({ where: { revoked_at: null }, orderBy: [{ granted_at: 'asc' }, { id: 'asc' }] });
      const ms = await tx.membership.findMany({ where: { id: { in: grants.map((g) => g.membership_id) } } });
      const owner = new Map(ms.map((m) => [m.id, m.user_id]));
      return grants.map((g) => view(g, owner.get(g.membership_id) ?? ''));
    });
  }

  /** Revoking never deletes: the row stays as history and access stops at once. */
  revoke(schoolId: string, id: string) {
    return this.prisma.withSchool(schoolId, async (tx) => {
      const g = await tx.accessGrant.findUnique({ where: { id } });
      if (!g) throw new AppError(404, 'NOT_FOUND', 'Grant not found');
      if (g.revoked_at) throw new AppError(409, 'ALREADY_REVOKED', 'Grant already revoked');
      const updated = await tx.accessGrant.update({ where: { id }, data: { revoked_at: new Date() } });
      const m = await tx.membership.findUnique({ where: { id: g.membership_id } });
      return view(updated, m?.user_id ?? '');
    });
  }
}

/**
 * Halaqat a supervisor may read through active grants: `null` means every halaqa of the school.
 * Called with an open school transaction, so RLS still applies.
 */
export async function supervisedHalaqaIds(tx: Tx, userId: string, schoolId: string): Promise<string[] | null> {
  const m = await tx.membership.findFirst({ where: { user_id: userId, school_id: schoolId, role: 'supervisor', status: 'active' } });
  if (!m) return [];
  const grants = await tx.accessGrant.findMany({ where: { membership_id: m.id, revoked_at: null } });
  if (grants.some((g) => g.scope_type === 'school')) return null;
  const sectionIds = grants.filter((g) => g.scope_type === 'section' && g.scope_id).map((g) => g.scope_id as string);
  const direct = grants.filter((g) => g.scope_type === 'halaqa' && g.scope_id).map((g) => g.scope_id as string);
  const inSections = sectionIds.length ? await tx.halaqa.findMany({ where: { section_id: { in: sectionIds } }, select: { id: true } }) : [];
  return [...new Set([...direct, ...inSections.map((h) => h.id)])];
}
