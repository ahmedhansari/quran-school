import { defineConfig } from 'prisma/config';

export default defineConfig({
  schema: 'prisma/schema.prisma',
  migrations: { path: 'prisma/migrations' },
  datasource: {
    // The migration user owns the tables; the app connects as `app_user` (no BYPASSRLS).
    url:
      process.env.MIGRATION_DATABASE_URL ??
      'postgresql://postgres:postgres@localhost:5432/quran_school',
  },
});
