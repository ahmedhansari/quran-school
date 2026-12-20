-- Phase-2 mushaf data: the line where each ayah starts/ends, the non-text lines of each page, and the 480 thumn starts.
-- Additive: three new tables, nothing else is touched. Quarter, half-hizb, hizb and juz are derived from the thumn number.
CREATE TABLE "ayah_lines" (
  "edition_id" UUID NOT NULL REFERENCES "mushaf_editions"("id"),
  "surah" SMALLINT NOT NULL,
  "ayah" SMALLINT NOT NULL,
  "start_page" SMALLINT NOT NULL,
  "start_line" SMALLINT NOT NULL CHECK ("start_line" BETWEEN 1 AND 15),
  "end_page" SMALLINT NOT NULL,
  "end_line" SMALLINT NOT NULL CHECK ("end_line" BETWEEN 1 AND 15),
  PRIMARY KEY ("edition_id", "surah", "ayah")
);

CREATE TABLE "page_lines" (
  "edition_id" UUID NOT NULL REFERENCES "mushaf_editions"("id"),
  "page" SMALLINT NOT NULL,
  "line" SMALLINT NOT NULL CHECK ("line" BETWEEN 1 AND 15),
  "type" TEXT NOT NULL CHECK ("type" IN ('surah_header', 'basmalah', 'other')),
  PRIMARY KEY ("edition_id", "page", "line")
);

CREATE TABLE "edition_divisions" (
  "edition_id" UUID NOT NULL REFERENCES "mushaf_editions"("id"),
  "thumn" SMALLINT NOT NULL CHECK ("thumn" BETWEEN 1 AND 480),
  "surah" SMALLINT NOT NULL,
  "ayah" SMALLINT NOT NULL,
  "page" SMALLINT NOT NULL,
  "line" SMALLINT NOT NULL CHECK ("line" BETWEEN 1 AND 15),
  PRIMARY KEY ("edition_id", "thumn")
);
