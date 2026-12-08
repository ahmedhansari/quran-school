-- Per-edition surah counts (riwayat count ayahs differently), juz starts, and the page where an ayah ends.
-- Additive: two columns are loosened (surahs.ayah_count, ayah_pages.hizb_quarter) and one column and two tables are added.
ALTER TABLE "surahs" ALTER COLUMN "ayah_count" DROP NOT NULL;
ALTER TABLE "ayah_pages" ALTER COLUMN "hizb_quarter" DROP NOT NULL;
ALTER TABLE "ayah_pages" ADD COLUMN "last_page" SMALLINT;

CREATE TABLE "edition_surahs" (
  "edition_id" UUID NOT NULL REFERENCES "mushaf_editions"("id"),
  "surah" SMALLINT NOT NULL,
  "ayah_count" SMALLINT NOT NULL,
  PRIMARY KEY ("edition_id", "surah")
);

CREATE TABLE "edition_juz_starts" (
  "edition_id" UUID NOT NULL REFERENCES "mushaf_editions"("id"),
  "juz" SMALLINT NOT NULL,
  "surah" SMALLINT NOT NULL,
  "ayah" SMALLINT NOT NULL,
  PRIMARY KEY ("edition_id", "juz")
);
