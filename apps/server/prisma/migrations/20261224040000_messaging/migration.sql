-- Additive (spec 003, module 6): messages between a guardian and a teacher or the school.
ALTER TABLE "schools" ADD COLUMN "messaging_hours_start" SMALLINT NOT NULL DEFAULT 480;
ALTER TABLE "schools" ADD COLUMN "messaging_hours_end" SMALLINT NOT NULL DEFAULT 1200;
CREATE TABLE "message_threads" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "school_id" UUID NOT NULL,
  "guardian_user_id" UUID NOT NULL,
  "student_id" UUID NOT NULL,
  "teacher_membership_id" UUID,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "message_threads_pkey" PRIMARY KEY ("id")
);
CREATE INDEX "message_threads_school_id_guardian_user_id_idx" ON "message_threads"("school_id", "guardian_user_id");
CREATE INDEX "message_threads_school_id_teacher_membership_id_idx" ON "message_threads"("school_id", "teacher_membership_id");
CREATE TABLE "messages" (
  "id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "thread_id" UUID NOT NULL,
  "sender_user_id" UUID NOT NULL,
  "body" TEXT NOT NULL,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "messages_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "messages_body_check" CHECK (char_length("body") BETWEEN 1 AND 1000)
);
CREATE INDEX "messages_thread_id_created_at_idx" ON "messages"("thread_id", "created_at");
CREATE TABLE "message_reads" (
  "thread_id" UUID NOT NULL,
  "user_id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "read_at" TIMESTAMPTZ NOT NULL,
  CONSTRAINT "message_reads_pkey" PRIMARY KEY ("thread_id", "user_id")
);
CREATE INDEX "message_reads_school_id_idx" ON "message_reads"("school_id");
