import { Redis } from 'ioredis';

/** A new Redis connection from REDIS_URL (default: local Redis). BullMQ in ESM needs a ready client, not options. */
export const newRedis = () =>
  new Redis(process.env.REDIS_URL ?? 'redis://localhost:6379', { maxRetriesPerRequest: null, lazyConnect: false });
export const queuePrefix = () => process.env.QUEUE_PREFIX ?? 'qs';
