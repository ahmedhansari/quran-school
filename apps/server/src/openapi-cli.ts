// pnpm openapi: writes openapi.json from the real routes (used by the Schemathesis job in CI).
import { writeFileSync } from 'node:fs';
import { NestFactory } from '@nestjs/core';
import type { NestExpressApplication } from '@nestjs/platform-express';
import { DocumentBuilder, SwaggerModule } from '@nestjs/swagger';
import { AppModule } from './app.module.js';
import { configureApp } from './app.setup.js';

const app = await NestFactory.create<NestExpressApplication>(AppModule, { logger: ['error'] });
configureApp(app);
app.setGlobalPrefix('api/v1');
const config = new DocumentBuilder()
  .setTitle('Quran School API')
  .setVersion('1')
  .addServer('/api/v1')
  .addBearerAuth()
  .build();
const doc = SwaggerModule.createDocument(app, config, { ignoreGlobalPrefix: true });
writeFileSync(process.argv[2] ?? 'openapi.json', JSON.stringify(doc, null, 2));
await app.close();
