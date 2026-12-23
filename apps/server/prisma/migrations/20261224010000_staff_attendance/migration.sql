-- Additive (spec 003, module 3): attendance of teachers and staff.
CREATE TABLE "staff_attendance_events" (
  "id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "membership_id" UUID NOT NULL,
  "session_date" DATE NOT NULL,
  "status" "attendance_status" NOT NULL,
  "recorded_by" UUID NOT NULL,
  "recorded_at" TIMESTAMPTZ NOT NULL,
  "received_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "staff_attendance_events_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "staff_attendance_events_school_id_session_date_idx" ON "staff_attendance_events"("school_id", "session_date");
CREATE INDEX "staff_att_school_member_date_idx" ON "staff_attendance_events"("school_id", "membership_id", "session_date");
