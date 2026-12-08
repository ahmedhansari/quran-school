-- Rollback. The restored NOT NULL columns get 0 where they hold no value.
DROP TABLE IF EXISTS "edition_juz_starts";
DROP TABLE IF EXISTS "edition_surahs";
ALTER TABLE "ayah_pages" DROP COLUMN IF EXISTS "last_page";
UPDATE "ayah_pages" SET "hizb_quarter" = 0 WHERE "hizb_quarter" IS NULL;
ALTER TABLE "ayah_pages" ALTER COLUMN "hizb_quarter" SET NOT NULL;
UPDATE "surahs" SET "ayah_count" = 0 WHERE "ayah_count" IS NULL;
ALTER TABLE "surahs" ALTER COLUMN "ayah_count" SET NOT NULL;
