-- Additive: phone notification addresses. Global like refresh_tokens: a device belongs to a person, not a school.
CREATE TABLE "push_tokens" (
  "token" TEXT NOT NULL,
  "user_id" UUID NOT NULL,
  "device_id" TEXT NOT NULL,
  "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT "push_tokens_pkey" PRIMARY KEY ("token")
);
CREATE UNIQUE INDEX "push_tokens_user_id_device_id_key" ON "push_tokens"("user_id", "device_id");
