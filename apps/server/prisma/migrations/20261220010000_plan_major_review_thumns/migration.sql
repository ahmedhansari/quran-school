-- Additive: major review amount in thumns (1 thumn, 2 quarter, 4 half hizb, 8 hizb, 16 juz). NULL keeps using major_review_juz.
ALTER TABLE "memorization_plans" ADD COLUMN "major_review_thumns" SMALLINT;
ALTER TABLE "memorization_plans" ADD CONSTRAINT "memorization_plans_major_review_thumns_check"
  CHECK ("major_review_thumns" IS NULL OR "major_review_thumns" BETWEEN 1 AND 480);
