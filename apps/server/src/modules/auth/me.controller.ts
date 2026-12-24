import { Body, Controller, Get, Put, Req } from '@nestjs/common';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { AuthService, publicUser } from './auth.service.js';
import { PushTokenDto } from './dto.js';

@Controller('me')
export class MeController {
  constructor(
    private readonly auth: AuthService,
    private readonly prisma: PrismaService,
  ) {}

  @Get()
  async me(@Req() req: { user: { id: string }; userRecord: Parameters<typeof publicUser>[0] }) {
    return { user: publicUser(req.userRecord), memberships: await this.auth.memberships(req.user.id), organizations: await this.auth.organizations(req.user.id) };
  }

  /** Where to reach this device with a notification. */
  @Put('push-token')
  async pushToken(@Body() dto: PushTokenDto, @Req() req: { user: { id: string } }) {
    await this.auth.setPushToken(req.user.id, dto.device_id, dto.token);
    return { registered: true };
  }

  /** { school_id: { feature: boolean } } for every school the user belongs to. */
  @Get('features')
  async features(@Req() req: { user: { id: string } }) {
    const result: Record<string, Record<string, boolean>> = {};
    const schools = [...new Set((await this.auth.memberships(req.user.id)).map((m) => m.school_id))];
    for (const schoolId of schools) {
      const rows = await this.prisma.withSchool(schoolId, (tx) => tx.featureFlag.findMany({ orderBy: { feature: 'asc' } }));
      result[schoolId] = Object.fromEntries(rows.map((r) => [r.feature, r.enabled]));
    }
    return result;
  }
}
