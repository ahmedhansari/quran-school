import type { NestExpressApplication } from '@nestjs/platform-express';

/** Settings shared by main.ts and the test app. 500 events exceed Express's default 100kb body limit. */
export function configureApp(app: NestExpressApplication, env: Record<string, string | undefined> = process.env) {
  app.useBodyParser('json', { limit: '2mb' });
  // Behind a hosting proxy every request seems to come from the proxy, and the per-address rate limit would
  // count the whole school as one person. TRUST_PROXY is how many proxies stand in front (Render: 1).
  if (env.TRUST_PROXY) {
    const hops = Number(env.TRUST_PROXY);
    if (!Number.isInteger(hops) || hops < 1 || hops > 5) throw new Error('TRUST_PROXY must be a number of proxies from 1 to 5');
    app.set('trust proxy', hops);
  }
}
