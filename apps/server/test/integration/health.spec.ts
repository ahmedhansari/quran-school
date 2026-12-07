import { afterAll, beforeAll, describe, expect, it } from 'vitest';
import type { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { CommonModule } from '../../src/common/common.module.js';
import { PrismaModule } from '../../src/common/prisma/prisma.module.js';
import { AuthModule } from '../../src/modules/auth/auth.module.js';
import { HealthModule } from '../../src/modules/health/health.module.js';

describe('GET /health', () => {
  let app: INestApplication;
  beforeAll(async () => {
    process.env.MIN_SUPPORTED_APP_VERSION = '9.9.9'; // a monitor sends no X-App-Version: health must not need it
    const mod = await Test.createTestingModule({
      imports: [PrismaModule, AuthModule, HealthModule, CommonModule.forRoot({ ipLimit: 1e6, userLimit: 1e6 })],
    }).compile();
    app = mod.createNestApplication();
    await app.init();
  });
  afterAll(async () => {
    delete process.env.MIN_SUPPORTED_APP_VERSION;
    await app.close();
  });

  it('answers 200 without a token or app version, reporting database and redis', async () => {
    const res = await request(app.getHttpServer()).get('/health').expect(200);
    expect(res.body).toEqual({ status: 'ok', checks: { database: 'up', redis: 'up' } });
  });

  it('exposes nothing else (no versions, hosts or settings)', async () => {
    const res = await request(app.getHttpServer()).get('/health');
    expect(Object.keys(res.body).sort()).toEqual(['checks', 'status']);
  });

  it('answers 503 and names the failing dependency when redis is unreachable', async () => {
    const saved = process.env.REDIS_URL;
    process.env.REDIS_URL = 'redis://127.0.0.1:1';
    try {
      const res = await request(app.getHttpServer()).get('/health').expect(503);
      expect(res.body).toEqual({ status: 'degraded', checks: { database: 'up', redis: 'down' } });
    } finally {
      process.env.REDIS_URL = saved;
      if (saved === undefined) delete process.env.REDIS_URL;
    }
  });
});
