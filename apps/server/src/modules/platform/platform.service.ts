import { Injectable } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { KNOWN_FEATURES } from '../feature-flags/features.js';

@Injectable()
export class PlatformService {
  constructor(private readonly prisma: PrismaService) {}

  /** Every active school with its switches. Each school is read inside its own scope, as the timed jobs do. */
  async schools() {
    const ids = await this.prisma.client.$queryRaw<{ id: string }[]>`SELECT id::text FROM job_schools()`;
    const items = [];
    for (const { id } of ids) {
      const item = await this.prisma.withSchool(id, async (tx) => {
          const school = await tx.school.findUnique({ where: { id }, select: { name: true, organization_id: true } });
          if (!school) return null; // removed since the ids were listed
          const on = new Set((await tx.featureFlag.findMany({ where: { school_id: id, enabled: true } })).map((f) => f.feature));
          return { id, ...school, features: Object.fromEntries(KNOWN_FEATURES.map((f) => [f, on.has(f)])) };
      });
      if (item) items.push(item);
    }
    return { items: items.sort((a, b) => a.name.localeCompare(b.name, 'ar')) };
  }

  async organizations() {
    return { items: await this.prisma.client.organization.findMany({ select: { id: true, name: true }, orderBy: [{ name: 'asc' }, { id: 'asc' }] }) };
  }
}
