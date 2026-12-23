-- Additive (spec 003, module 5): consent per guardian and channel, and the outgoing message queue.
ALTER TABLE "schools" ADD COLUMN "external_monthly_cap" INTEGER NOT NULL DEFAULT 500;
CREATE TABLE "guardian_channel_consents" (
  "guardian_user_id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "channel" TEXT NOT NULL,
  "granted_at" TIMESTAMPTZ NOT NULL,
  "revoked_at" TIMESTAMPTZ,
  CONSTRAINT "guardian_channel_consents_pkey" PRIMARY KEY ("guardian_user_id", "school_id", "channel")
);
CREATE INDEX "guardian_channel_consents_school_id_idx" ON "guardian_channel_consents"("school_id");
CREATE TABLE "outbound_messages" (
  "id" UUID NOT NULL DEFAULT gen_random_uuid(),
  "school_id" UUID NOT NULL,
  "guardian_user_id" UUID NOT NULL,
  "student_id" UUID NOT NULL,
  "channel" TEXT NOT NULL,
  "template" TEXT NOT NULL,
  "params" JSONB NOT NULL,
  "dedupe_key" TEXT NOT NULL,
  "status" TEXT NOT NULL DEFAULT 'queued',
  "attempts" SMALLINT NOT NULL DEFAULT 0,
  "last_error" TEXT,
  "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "sent_at" TIMESTAMPTZ,
  CONSTRAINT "outbound_messages_pkey" PRIMARY KEY ("id"),
  CONSTRAINT "outbound_messages_status_check" CHECK ("status" IN ('queued', 'sent', 'failed', 'capped'))
);
CREATE UNIQUE INDEX "outbound_messages_dedupe_key_key" ON "outbound_messages"("dedupe_key");
CREATE INDEX "outbound_messages_school_id_status_idx" ON "outbound_messages"("school_id", "status");
CREATE INDEX "outbound_messages_school_id_sent_at_idx" ON "outbound_messages"("school_id", "sent_at");
