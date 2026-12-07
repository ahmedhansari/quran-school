-- AlterTable
ALTER TABLE "schools" ALTER COLUMN "study_days" SET DEFAULT ARRAY[0, 1, 2, 3, 4]::SMALLINT[],
ALTER COLUMN "weekly_summary_time" SET DEFAULT '18:00'::time;

-- CreateTable
CREATE TABLE "setup_codes" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "user_id" UUID NOT NULL,
    "code_hash" TEXT NOT NULL,
    "created_by" UUID NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "used_at" TIMESTAMPTZ,

    CONSTRAINT "setup_codes_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "setup_codes_school_id_idx" ON "setup_codes"("school_id");

-- CreateIndex
CREATE INDEX "setup_codes_user_id_idx" ON "setup_codes"("user_id");
