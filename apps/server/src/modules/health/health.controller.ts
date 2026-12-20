import { Controller, Get, Res } from '@nestjs/common';
import { SkipAppVersion } from '../../common/app-version/skip-app-version.decorator.js';
import { PrismaService } from '../../common/prisma/prisma.service.js';
import { newRedis } from '../../common/queue/redis.js';
import { Public } from '../auth/public.decorator.js';

const within = <T>(p: Promise<T>, ms = 2000) =>
  Promise.race([p, new Promise<never>((_, rej) => setTimeout(() => rej(new Error('timeout')), ms))]);

/** For uptime monitors and the load balancer. Reports only up/down per dependency; nothing about the system itself. */
@Controller('health')
@Public()
@SkipAppVersion()
export class HealthController {
  constructor(private readonly prisma: PrismaService) {}

  @Get()
  async check(@Res({ passthrough: true }) res: { status(code: number): unknown }) {
    const database = await within(this.prisma.client.$queryRaw`SELECT 1`).then(() => 'up' as const, () => 'down' as const);
    const redis = await this.pingRedis();
    const ok = database === 'up' && redis === 'up';
    if (!ok) res.status(503);
    return { status: ok ? 'ok' : 'degraded', checks: { database, redis } };
  }

  private async pingRedis() {
    const r = newRedis();
    r.on('error', () => {});
    try {
      await within(r.ping());
      return 'up' as const;
    } catch {
      return 'down' as const;
    } finally {
      r.disconnect();
    }
  }
}
