import { NestFactory } from '@nestjs/core';
import { initSentry } from './common/telemetry/report.js';
import { AppModule } from './app.module.js';

initSentry();

async function bootstrap() {
  const app = await NestFactory.create(AppModule);
  app.setGlobalPrefix('api/v1');
  await app.listen(process.env.PORT ?? 3000);
}
await bootstrap();
