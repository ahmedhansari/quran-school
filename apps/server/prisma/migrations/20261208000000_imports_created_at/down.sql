-- Rollback: additive migration, safe to drop.
ALTER TABLE "imports" DROP COLUMN IF EXISTS "created_at";
