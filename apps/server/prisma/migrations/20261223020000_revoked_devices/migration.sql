-- Additive: devices withdrawn by a school admin. Global like refresh_tokens: a device belongs to a person.
CREATE TABLE "revoked_devices" (
  "user_id" UUID NOT NULL,
  "device_id" TEXT NOT NULL,
  "revoked_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
  "revoked_by" UUID NOT NULL,
  CONSTRAINT "revoked_devices_pkey" PRIMARY KEY ("user_id", "device_id")
);
