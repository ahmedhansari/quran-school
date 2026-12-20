import pg from 'pg';
import { seedMushaf } from './seed.js';

// pnpm db:seed (after build). Uses the owner connection: reference tables are read-only for the app user.
const pool = new pg.Pool({ connectionString: process.env.MIGRATION_DATABASE_URL ?? 'postgresql://postgres:postgres@localhost:5432/quran_school' });
try {
  await seedMushaf(pool);
  console.log('mushaf data seeded');
} finally {
  await pool.end();
}
