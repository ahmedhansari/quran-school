-- AlterTable
ALTER TABLE "schools" ALTER COLUMN "study_days" SET DEFAULT ARRAY[0, 1, 2, 3, 4]::SMALLINT[],
ALTER COLUMN "weekly_summary_time" SET DEFAULT '18:00'::time;

-- CreateTable
CREATE TABLE "login_attempts" (
    "id" BIGSERIAL NOT NULL,
    "phone" TEXT NOT NULL,
    "success" BOOLEAN NOT NULL,
    "ip" TEXT,
    "at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "login_attempts_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "login_attempts_phone_at_idx" ON "login_attempts"("phone", "at");
