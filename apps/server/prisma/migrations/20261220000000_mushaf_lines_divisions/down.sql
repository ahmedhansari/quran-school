-- Rollback: drops the three phase-2 tables (data is reloaded from packages/quran-data by `pnpm db:seed`).
DROP TABLE IF EXISTS "edition_divisions";
DROP TABLE IF EXISTS "page_lines";
DROP TABLE IF EXISTS "ayah_lines";
