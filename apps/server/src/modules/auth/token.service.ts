import { Injectable } from '@nestjs/common';
import { JwtService } from '@nestjs/jwt';
import { createHash, randomBytes, randomUUID } from 'node:crypto';
import { PrismaService, type Tx } from '../../common/prisma/prisma.service.js';

export const REFRESH_TTL_DAYS = 30;
export const sha256 = (s: string) => createHash('sha256').update(s).digest('hex');

type Db = Pick<Tx, 'refreshToken'>;

@Injectable()
export class TokenService {
  constructor(
    private readonly jwt: JwtService,
    private readonly prisma: PrismaService,
  ) {}

  /** 15-minute access token (expiry set in AuthModule) + a rotating opaque refresh token. */
  async issue(userId: string, deviceId: string, familyId: string = randomUUID(), db: Db = this.prisma.client) {
    const access_token = await this.jwt.signAsync({ sub: userId });
    const refresh_token = randomBytes(32).toString('base64url');
    await db.refreshToken.create({
      data: {
        user_id: userId,
        token_hash: sha256(refresh_token),
        family_id: familyId,
        device_id: deviceId,
        expires_at: new Date(Date.now() + REFRESH_TTL_DAYS * 86_400_000),
      },
    });
    return { access_token, refresh_token };
  }

  verifyAccess(token: string): Promise<{ sub: string }> {
    return this.jwt.verifyAsync(token);
  }
}
