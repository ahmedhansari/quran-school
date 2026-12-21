-- Additive: new recitation amount in thumns (1 thumn, 2 quarter, 4 half hizb, 8 hizb). Used only when daily_new_ayahs is NULL.
ALTER TABLE "memorization_plans" ADD COLUMN "daily_new_thumns" SMALLINT;
ALTER TABLE "memorization_plans" ADD CONSTRAINT "memorization_plans_daily_new_thumns_check"
  CHECK ("daily_new_thumns" IS NULL OR "daily_new_thumns" BETWEEN 1 AND 480);
