-- Rollback: drops the thumn amount; plans fall back to daily_new_ayahs / daily_new_lines.
ALTER TABLE "memorization_plans" DROP CONSTRAINT IF EXISTS "memorization_plans_daily_new_thumns_check";
ALTER TABLE "memorization_plans" DROP COLUMN IF EXISTS "daily_new_thumns";
