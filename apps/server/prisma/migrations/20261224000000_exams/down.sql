DROP TABLE IF EXISTS "exam_results";
DROP TABLE IF EXISTS "exam_assignments";
ALTER TABLE "schools" DROP COLUMN IF EXISTS "exam_pass_mark";
ALTER TABLE "schools" DROP COLUMN IF EXISTS "exam_unit_juz";
