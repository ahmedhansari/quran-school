import { Body, Controller, Headers, HttpCode, Ip, Post } from '@nestjs/common';
import { AuthService } from './auth.service.js';
import { LoginDto, RedeemDto, RefreshDto, SetupCodeRedeemDto } from './dto.js';
import { LinkCodesService } from './link-codes.service.js';
import { SetupCodesService } from './setup-codes.service.js';
import { Public } from './public.decorator.js';

const device = (h?: string) => (h && h.length <= 100 ? h : 'unknown');

@Controller('auth')
@Public()
export class AuthController {
  constructor(
    private readonly auth: AuthService,
    private readonly linkCodes: LinkCodesService,
    private readonly setupCodes: SetupCodesService,
  ) {}

  @Post('login')
  login(@Body() dto: LoginDto, @Headers('x-device-id') deviceId: string | undefined, @Ip() ip: string) {
    return this.auth.login(dto.phone, dto.password, device(deviceId), ip);
  }

  @Post('refresh')
  refresh(@Body() dto: RefreshDto, @Headers('x-device-id') deviceId: string | undefined) {
    return this.auth.refresh(dto.refresh_token, device(deviceId));
  }

  @Post('logout')
  @HttpCode(204)
  async logout(@Body() dto: RefreshDto) {
    await this.auth.logout(dto.refresh_token);
  }

  @Post('link-code/redeem')
  redeem(@Body() dto: RedeemDto, @Headers('x-device-id') deviceId: string | undefined) {
    return this.linkCodes.redeem(dto, device(deviceId));
  }

  @Post('setup-code/redeem')
  redeemSetup(@Body() dto: SetupCodeRedeemDto, @Headers('x-device-id') deviceId: string | undefined) {
    return this.setupCodes.redeem(dto, device(deviceId));
  }
}
