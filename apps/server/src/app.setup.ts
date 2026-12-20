import type { NestExpressApplication } from '@nestjs/platform-express';

/** Settings shared by main.ts and the test app. 500 events exceed Express's default 100kb body limit. */
export function configureApp(app: NestExpressApplication) {
  app.useBodyParser('json', { limit: '2mb' });
}
