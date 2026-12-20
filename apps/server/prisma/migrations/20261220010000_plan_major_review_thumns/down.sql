-- Rollback: drops the thumn amount; plans fall back to major_review_juz.
ALTER TABLE "memorization_plans" DROP CONSTRAINT IF EXISTS "memorization_plans_major_review_thumns_check";
ALTER TABLE "memorization_plans" DROP COLUMN IF EXISTS "major_review_thumns";
