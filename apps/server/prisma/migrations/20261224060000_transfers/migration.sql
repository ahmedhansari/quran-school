-- Additive (spec 003, module 8): moving a student to another school, with the guardian's consent.
CREATE TABLE "transfer_requests" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "from_school_id" UUID NOT NULL,
  "to_school_id" UUID,
  "from_student_id" UUID NOT NULL,
  "guardian_user_id" UUID NOT NULL,
  "code_hash" TEXT NOT NULL,
  "status" TEXT NOT NULL DEFAULT 'offered',
  "guardian_consent_at" TIMESTAMPTZ NOT NULL,
  "expires_at" TIMESTAMPTZ NOT NULL,
  "from_admin_approved_at" TIMESTAMPTZ,
  "snapshot" JSONB,
  "to_student_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "completed_at" TIMESTAMPTZ,
  CONSTRAINT "transfer_requests_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "transfer_requests_status_check" CHECK ("status" IN ('offered', 'claimed', 'ready', 'completed', 'cancelled'))
);
CREATE UNIQUE INDEX "transfer_requests_code_hash_key" ON "transfer_requests"("code_hash");
CREATE INDEX "transfer_requests_from_school_id_idx" ON "transfer_requests"("from_school_id");
CREATE INDEX "transfer_requests_to_school_id_idx" ON "transfer_requests"("to_school_id");
