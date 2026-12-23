-- Additive (spec 003, module 4): the teacher's text and voice notes.
CREATE TABLE "teacher_notes" (
  "id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "student_id" UUID NOT NULL,
  "recitation_event_id" UUID,
  "author_membership_id" UUID NOT NULL,
  "kind" TEXT NOT NULL,
  "body" TEXT,
  "audio_key" TEXT,
  "audio_mime" TEXT,
  "audio_seconds" SMALLINT,
  "recorded_at" TIMESTAMPTZ NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "audio_deleted_at" TIMESTAMPTZ,
  CONSTRAINT "teacher_notes_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "teacher_notes_kind_check" CHECK ("kind" IN ('text', 'audio')),
  CONSTRAINT "teacher_notes_body_check" CHECK ("body" IS NULL OR char_length("body") BETWEEN 1 AND 500),
  CONSTRAINT "teacher_notes_audio_check" CHECK ("audio_seconds" IS NULL OR "audio_seconds" BETWEEN 1 AND 60)
);
CREATE INDEX "teacher_notes_school_id_student_id_recorded_at_idx" ON "teacher_notes"("school_id", "student_id", "recorded_at");
