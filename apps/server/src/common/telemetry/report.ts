import * as Sentry from '@sentry/node';
import { scrubEvent } from './scrub.js';

let enabled = false;

/** No DSN → telemetry stays off (dev, tests). Sentry is the only monitoring service allowed. */
export function initSentry(dsn = process.env.SENTRY_DSN) {
  if (!dsn || enabled) return;
  Sentry.init({
    dsn,
    environment: process.env.NODE_ENV ?? 'development',
    tracesSampleRate: 0,
    beforeSend: (event) => scrubEvent(event),
  });
  enabled = true;
}

export function reportError(err: unknown) {
  if (enabled) Sentry.captureException(err);
}
