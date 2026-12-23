-- Additive (spec 003, module 7): the waiting list.
CREATE TABLE "waiting_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "school_id" UUID NOT NULL,
  "student_name" TEXT NOT NULL,
  "guardian_name" TEXT NOT NULL,
  "guardian_phone" TEXT NOT NULL,
  "gender" "gender" NOT NULL,
  "birth_date" DATE,
  "notes" TEXT,
  "status" TEXT NOT NULL DEFAULT 'waiting',
  "position" INTEGER NOT NULL,
  "student_id" UUID,
  "decision_note" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "decided_at" TIMESTAMPTZ,
  CONSTRAINT "waiting_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "waiting_requests_status_check" CHECK ("status" IN ('waiting', 'accepted', 'rejected', 'withdrawn'))
);
CREATE UNIQUE INDEX "waiting_requests_school_id_position_key" ON "waiting_requests"("school_id", "position");
CREATE INDEX "waiting_requests_school_id_status_idx" ON "waiting_requests"("school_id", "status");
