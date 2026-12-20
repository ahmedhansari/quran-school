import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import type { AuthUser } from '../../common/school-scope/school-scope.guard.js';

@Injectable()
export class OrganizationsService {
  constructor(private readonly prisma: PrismaService) {}

  create(name: string) {
    return this.prisma.client.organization.create({ data: { name }, select: { id: true, name: true, status: true } });
  }

  async summary(orgId: string, user: AuthUser) {
    const notFound = () => new AppError(404, 'NOT_FOUND', 'Organization not found');
    const org = await this.prisma.client.organization.findUnique({ where: { id: orgId } });
    if (!org) throw notFound();
    if (!user.isPlatformAdmin) {
      const member = await this.prisma.client.orgMembership.findUnique({
        where: { user_id_organization_id: { user_id: user.id, organization_id: orgId } },
      });
      if (!member) throw notFound();
    }
    // Cross-school by design, so it goes through a definer function that returns counts only.
    const schools = await this.prisma.client.$queryRaw<
      { school_id: string; name: string; status: string; students: number; halaqat: number; teachers: number }[]
    >`SELECT * FROM org_school_summary(${orgId}::uuid)`;
    return { organization: { id: org.id, name: org.name }, schools };
  }
}
