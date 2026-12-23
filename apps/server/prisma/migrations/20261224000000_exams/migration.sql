-- Additive (spec 003, module 1): the independent exam.
ALTER TABLE "schools" ADD COLUMN "exam_unit_juz" SMALLINT NOT NULL DEFAULT 1;
ALTER TABLE "schools" ADD COLUMN "exam_pass_mark" SMALLINT NOT NULL DEFAULT 70;
CREATE TABLE "exam_assignments" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "school_id" UUID NOT NULL,
  "student_id" UUID NOT NULL,
  "examiner_membership_id" UUID NOT NULL,
  "unit_juz" SMALLINT NOT NULL,
  "scheduled_for" DATE,
  "status" TEXT NOT NULL DEFAULT 'assigned',
  "created_by" UUID NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "exam_assignments_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "exam_assignments_school_id_student_id_idx" ON "exam_assignments"("school_id", "student_id");
CREATE INDEX "exam_assignments_school_id_examiner_membership_id_idx" ON "exam_assignments"("school_id", "examiner_membership_id");
CREATE TABLE "exam_results" (
  "id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "student_id" UUID NOT NULL,
  "assignment_id" UUID,
  "examiner_membership_id" UUID NOT NULL,
  "corrects_result_id" UUID,
  "from_surah" SMALLINT NOT NULL,
  "from_ayah" SMALLINT NOT NULL,
  "to_surah" SMALLINT NOT NULL,
  "to_ayah" SMALLINT NOT NULL,
  "score" SMALLINT NOT NULL,
  "outcome" TEXT NOT NULL,
  "note" TEXT,
  "recorded_at" TIMESTAMPTZ NOT NULL,
  "received_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "device_id" TEXT NOT NULL,
  "app_version" TEXT NOT NULL,
  CONSTRAINT "exam_results_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "exam_results_score_check" CHECK ("score" BETWEEN 0 AND 100),
  CONSTRAINT "exam_results_outcome_check" CHECK ("outcome" IN ('pass', 'retry'))
);
CREATE INDEX "exam_results_school_id_student_id_recorded_at_idx" ON "exam_results"("school_id", "student_id", "recorded_at");
