-- CreateEnum
CREATE TYPE "entity_status" AS ENUM ('active', 'suspended');

-- CreateEnum
CREATE TYPE "role" AS ENUM ('school_admin', 'supervisor', 'teacher', 'guardian', 'student');

-- CreateEnum
CREATE TYPE "membership_status" AS ENUM ('active', 'disabled');

-- CreateEnum
CREATE TYPE "gender" AS ENUM ('m', 'f');

-- CreateEnum
CREATE TYPE "student_status" AS ENUM ('active', 'graduated', 'transferred', 'left');

-- CreateEnum
CREATE TYPE "guardian_relation" AS ENUM ('father', 'mother', 'other');

-- CreateEnum
CREATE TYPE "grant_scope" AS ENUM ('school', 'section', 'halaqa');

-- CreateEnum
CREATE TYPE "job_status" AS ENUM ('parsing', 'preview', 'committing', 'done', 'failed', 'queued', 'running');

-- CreateTable
CREATE TABLE "organizations" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "name" TEXT NOT NULL,
    "status" "entity_status" NOT NULL DEFAULT 'active',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "organizations_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "users" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "phone" TEXT NOT NULL,
    "password_hash" TEXT NOT NULL,
    "display_name" TEXT NOT NULL,
    "is_platform_admin" BOOLEAN NOT NULL DEFAULT false,
    "locale" TEXT NOT NULL DEFAULT 'ar',
    "created_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "users_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "refresh_tokens" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "token_hash" TEXT NOT NULL,
    "family_id" UUID NOT NULL,
    "device_id" TEXT NOT NULL,
    "expires_at" TIMESTAMPTZ NOT NULL,
    "revoked_at" TIMESTAMPTZ,

    CONSTRAINT "refresh_tokens_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "org_memberships" (
    "user_id" UUID NOT NULL,
    "organization_id" UUID NOT NULL,

    CONSTRAINT "org_memberships_pkey" PRIMARY KEY ("user_id","organization_id")
);

-- CreateTable
CREATE TABLE "mushaf_editions" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "code" TEXT NOT NULL,
    "riwayah" TEXT NOT NULL,
    "name" TEXT NOT NULL,

    CONSTRAINT "mushaf_editions_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "surahs" (
    "number" SMALLINT NOT NULL,
    "name_ar" TEXT NOT NULL,
    "ayah_count" SMALLINT NOT NULL,

    CONSTRAINT "surahs_pkey" PRIMARY KEY ("number")
);

-- CreateTable
CREATE TABLE "ayah_pages" (
    "edition_id" UUID NOT NULL,
    "surah" SMALLINT NOT NULL,
    "ayah" SMALLINT NOT NULL,
    "page" SMALLINT NOT NULL,
    "juz" SMALLINT NOT NULL,
    "hizb_quarter" SMALLINT NOT NULL,

    CONSTRAINT "ayah_pages_pkey" PRIMARY KEY ("edition_id","surah","ayah")
);

-- CreateTable
CREATE TABLE "hijri_month_starts" (
    "hijri_year" SMALLINT NOT NULL,
    "hijri_month" SMALLINT NOT NULL,
    "gregorian_start" DATE NOT NULL,
    "announced" BOOLEAN NOT NULL DEFAULT true,

    CONSTRAINT "hijri_month_starts_pkey" PRIMARY KEY ("hijri_year","hijri_month")
);

-- CreateTable
CREATE TABLE "schools" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "organization_id" UUID,
    "name" TEXT NOT NULL,
    "logo_key" TEXT,
    "mushaf_edition_id" UUID NOT NULL,
    "timezone" TEXT NOT NULL DEFAULT 'Africa/Tripoli',
    "status" "entity_status" NOT NULL DEFAULT 'active',
    "study_days" SMALLINT[] DEFAULT ARRAY[0, 1, 2, 3, 4]::SMALLINT[],
    "weekly_summary_day" SMALLINT NOT NULL DEFAULT 6,
    "weekly_summary_time" TIME NOT NULL DEFAULT '18:00'::time,
    "riwayah_locked_at" TIMESTAMPTZ,
    "hijri_adjust_days" SMALLINT NOT NULL DEFAULT 0,

    CONSTRAINT "schools_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "memberships" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "user_id" UUID NOT NULL,
    "school_id" UUID NOT NULL,
    "role" "role" NOT NULL,
    "status" "membership_status" NOT NULL DEFAULT 'active',

    CONSTRAINT "memberships_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "sections" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "gender" "gender" NOT NULL,
    "location" TEXT,

    CONSTRAINT "sections_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "students" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "global_student_id" UUID NOT NULL,
    "school_id" UUID NOT NULL,
    "full_name" TEXT NOT NULL,
    "gender" "gender" NOT NULL,
    "birth_date" DATE,
    "photo_key" TEXT,
    "photo_consent" BOOLEAN NOT NULL DEFAULT false,
    "status" "student_status" NOT NULL DEFAULT 'active',
    "user_id" UUID,

    CONSTRAINT "students_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "guardian_links" (
    "guardian_user_id" UUID NOT NULL,
    "student_id" UUID NOT NULL,
    "school_id" UUID NOT NULL,
    "relation" "guardian_relation" NOT NULL DEFAULT 'other',

    CONSTRAINT "guardian_links_pkey" PRIMARY KEY ("guardian_user_id","student_id")
);

-- CreateTable
CREATE TABLE "link_codes" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "code_hash" TEXT NOT NULL,
    "guardian_phone" TEXT NOT NULL,
    "student_ids" UUID[],
    "expires_at" TIMESTAMPTZ NOT NULL,
    "used_at" TIMESTAMPTZ,

    CONSTRAINT "link_codes_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "halaqat" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "name" TEXT NOT NULL,
    "section_id" UUID,
    "level" TEXT,
    "schedule" JSONB NOT NULL DEFAULT '[]',
    "max_students" SMALLINT NOT NULL DEFAULT 20,
    "status" "entity_status" NOT NULL DEFAULT 'active',

    CONSTRAINT "halaqat_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "halaqa_teachers" (
    "halaqa_id" UUID NOT NULL,
    "membership_id" UUID NOT NULL,
    "school_id" UUID NOT NULL,
    "is_primary" BOOLEAN NOT NULL DEFAULT false,

    CONSTRAINT "halaqa_teachers_pkey" PRIMARY KEY ("halaqa_id","membership_id")
);

-- CreateTable
CREATE TABLE "enrollments" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "student_id" UUID NOT NULL,
    "halaqa_id" UUID NOT NULL,
    "from_date" DATE NOT NULL,
    "to_date" DATE,

    CONSTRAINT "enrollments_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "feature_flags" (
    "school_id" UUID NOT NULL,
    "feature" TEXT NOT NULL,
    "enabled" BOOLEAN NOT NULL DEFAULT false,
    "updated_by" UUID,
    "updated_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "feature_flags_pkey" PRIMARY KEY ("school_id","feature")
);

-- CreateTable
CREATE TABLE "access_grants" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "membership_id" UUID NOT NULL,
    "scope_type" "grant_scope" NOT NULL,
    "scope_id" UUID,
    "granted_by" UUID NOT NULL,
    "granted_at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "revoked_at" TIMESTAMPTZ,

    CONSTRAINT "access_grants_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "imports" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "uploaded_by" UUID NOT NULL,
    "file_key" TEXT NOT NULL,
    "status" "job_status" NOT NULL DEFAULT 'parsing',
    "preview" JSONB,
    "error_count" INTEGER NOT NULL DEFAULT 0,
    "row_count" INTEGER NOT NULL DEFAULT 0,

    CONSTRAINT "imports_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "exports" (
    "id" UUID NOT NULL DEFAULT gen_random_uuid(),
    "school_id" UUID NOT NULL,
    "requested_by" UUID NOT NULL,
    "status" "job_status" NOT NULL DEFAULT 'queued',
    "file_key" TEXT,
    "expires_at" TIMESTAMPTZ,

    CONSTRAINT "exports_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "audit_log" (
    "id" BIGSERIAL NOT NULL,
    "school_id" UUID,
    "actor_user_id" UUID NOT NULL,
    "action" TEXT NOT NULL,
    "entity_type" TEXT NOT NULL,
    "entity_id" UUID,
    "at" TIMESTAMPTZ NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "ip" TEXT,
    "device_id" TEXT,

    CONSTRAINT "audit_log_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "users_phone_key" ON "users"("phone");

-- CreateIndex
CREATE INDEX "refresh_tokens_user_id_idx" ON "refresh_tokens"("user_id");

-- CreateIndex
CREATE INDEX "refresh_tokens_family_id_idx" ON "refresh_tokens"("family_id");

-- CreateIndex
CREATE UNIQUE INDEX "mushaf_editions_code_key" ON "mushaf_editions"("code");

-- CreateIndex
CREATE INDEX "memberships_school_id_idx" ON "memberships"("school_id");

-- CreateIndex
CREATE UNIQUE INDEX "memberships_user_id_school_id_role_key" ON "memberships"("user_id", "school_id", "role");

-- CreateIndex
CREATE INDEX "sections_school_id_idx" ON "sections"("school_id");

-- CreateIndex
CREATE INDEX "students_school_id_idx" ON "students"("school_id");

-- CreateIndex
CREATE INDEX "students_global_student_id_idx" ON "students"("global_student_id");

-- CreateIndex
CREATE INDEX "guardian_links_school_id_idx" ON "guardian_links"("school_id");

-- CreateIndex
CREATE INDEX "link_codes_school_id_idx" ON "link_codes"("school_id");

-- CreateIndex
CREATE INDEX "halaqat_school_id_idx" ON "halaqat"("school_id");

-- CreateIndex
CREATE INDEX "halaqa_teachers_school_id_idx" ON "halaqa_teachers"("school_id");

-- CreateIndex
CREATE INDEX "enrollments_school_id_idx" ON "enrollments"("school_id");

-- CreateIndex
CREATE INDEX "enrollments_halaqa_id_idx" ON "enrollments"("halaqa_id");

-- CreateIndex
CREATE INDEX "access_grants_school_id_idx" ON "access_grants"("school_id");

-- CreateIndex
CREATE INDEX "access_grants_membership_id_idx" ON "access_grants"("membership_id");

-- CreateIndex
CREATE INDEX "imports_school_id_idx" ON "imports"("school_id");

-- CreateIndex
CREATE INDEX "exports_school_id_idx" ON "exports"("school_id");

-- CreateIndex
CREATE INDEX "audit_log_school_id_at_idx" ON "audit_log"("school_id", "at");

-- AddForeignKey
ALTER TABLE "refresh_tokens" ADD CONSTRAINT "refresh_tokens_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "org_memberships" ADD CONSTRAINT "org_memberships_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "org_memberships" ADD CONSTRAINT "org_memberships_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organizations"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "ayah_pages" ADD CONSTRAINT "ayah_pages_edition_id_fkey" FOREIGN KEY ("edition_id") REFERENCES "mushaf_editions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "schools" ADD CONSTRAINT "schools_organization_id_fkey" FOREIGN KEY ("organization_id") REFERENCES "organizations"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "schools" ADD CONSTRAINT "schools_mushaf_edition_id_fkey" FOREIGN KEY ("mushaf_edition_id") REFERENCES "mushaf_editions"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "memberships" ADD CONSTRAINT "memberships_user_id_fkey" FOREIGN KEY ("user_id") REFERENCES "users"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
