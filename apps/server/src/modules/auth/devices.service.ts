import { Injectable } from '@nestjs/common';
import { AppError } from '../../common/errors/app-error.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';

@Injectable()
export class DevicesService {
  constructor(private readonly prisma: PrismaService) {}

  private async assertMember(schoolId: string, userId: string) {
    const member = await this.prisma.withSchool(schoolId, (tx) => tx.membership.findFirst({ where: { user_id: userId, school_id: schoolId } }));
    if (!member) throw new AppError(404, 'NOT_FOUND', 'Member not found');
  }

  /** The devices this member has signed in on, and whether each was withdrawn. */
  async list(schoolId: string, userId: string) {
    await this.assertMember(schoolId, userId);
    const tokens = await this.prisma.client.refreshToken.findMany({ where: { user_id: userId }, select: { device_id: true, expires_at: true }, orderBy: { expires_at: 'desc' } });
    const revoked = new Set((await this.prisma.client.revokedDevice.findMany({ where: { user_id: userId } })).map((r) => r.device_id));
    const seen = new Map<string, Date>();
    for (const t of tokens) if (!seen.has(t.device_id)) seen.set(t.device_id, t.expires_at);
    return { items: [...seen].map(([device_id, session_expires_at]) => ({ device_id, session_expires_at, revoked: revoked.has(device_id) })) };
  }

  async revoke(schoolId: string, adminId: string, userId: string, deviceId: string) {
    await this.assertMember(schoolId, userId);
    const known = await this.prisma.client.refreshToken.findFirst({ where: { user_id: userId, device_id: deviceId } });
    if (!known) throw new AppError(404, 'NOT_FOUND', 'Device not found');
    await this.prisma.client.revokedDevice.upsert({
      where: { user_id_device_id: { user_id: userId, device_id: deviceId } },
      create: { user_id: userId, device_id: deviceId, revoked_by: adminId },
      update: { revoked_at: new Date(), revoked_by: adminId },
    });
    await this.prisma.client.pushToken.deleteMany({ where: { user_id: userId, device_id: deviceId } });
    return { device_id: deviceId, revoked: true };
  }
}
