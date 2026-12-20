import { Injectable, type OnModuleDestroy } from '@nestjs/common';
import { PrismaPg } from '@prisma/adapter-pg';
import { PrismaClient } from '../../generated/prisma/client.js';

export type Tx = Parameters<Parameters<PrismaClient['$transaction']>[0]>[0];

/**
 * The only way to touch school-scoped data. `withSchool` opens a transaction and sets
 * `app.school_id` with SET LOCAL semantics, which the RLS policies read. The setting
 * disappears when the transaction ends, so a pooled connection never leaks a school.
 */
@Injectable()
export class PrismaService implements OnModuleDestroy {
  readonly client: PrismaClient;

  constructor() {
    const connectionString =
      process.env.DATABASE_URL ?? 'postgresql://app_user:app_user@localhost:5432/quran_school';
    this.client = new PrismaClient({ adapter: new PrismaPg({ connectionString }) });
  }

  /** `timeout` (ms) is for bulk work such as an import; the default suits ordinary requests. */
  withSchool<T>(schoolId: string, fn: (tx: Tx) => Promise<T>, opts?: { timeout?: number }): Promise<T> {
    return this.client.$transaction(
      async (tx) => {
        await tx.$executeRaw`SELECT set_config('app.school_id', ${schoolId}, true)`;
        return fn(tx);
      },
      opts?.timeout ? { timeout: opts.timeout, maxWait: 10_000 } : undefined,
    );
  }

  async onModuleDestroy() {
    await this.client.$disconnect();
  }
}
