import { Module } from '@nestjs/common';
import { APP_GUARD } from '@nestjs/core';
import { JwtModule } from '@nestjs/jwt';
import { AuthController } from './auth.controller.js';
import { DevicesService } from './devices.service.js';
import { AuthService } from './auth.service.js';
import { JwtAuthGuard } from './jwt-auth.guard.js';
import { LinkCodesController } from './link-codes.controller.js';
import { LinkCodesService } from './link-codes.service.js';
import { MembersController } from './members.controller.js';
import { MeController } from './me.controller.js';
import { SetupCodesService } from './setup-codes.service.js';
import { TokenService } from './token.service.js';

export function jwtSecret(): string {
  const s = process.env.JWT_SECRET;
  if (process.env.NODE_ENV === 'production') {
    if (!s || s.length < 32) throw new Error('JWT_SECRET must be set (32+ chars) in production');
    return s;
  }
  return s ?? 'dev-only-secret-do-not-use-in-production';
}

@Module({
  imports: [JwtModule.register({ secret: jwtSecret(), signOptions: { expiresIn: 15 * 60 } })],
  controllers: [AuthController, MeController, LinkCodesController, MembersController],
  providers: [AuthService, TokenService, LinkCodesService, SetupCodesService, DevicesService, { provide: APP_GUARD, useClass: JwtAuthGuard }],
  exports: [AuthService, TokenService],
})
export class AuthModule {}
