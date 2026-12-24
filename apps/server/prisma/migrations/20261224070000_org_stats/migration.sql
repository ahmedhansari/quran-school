-- Additive (spec 003, module 9): nightly aggregates per school for the supervising organisation. No personal data.
CREATE TABLE "org_daily_stats" (
  "organization_id" UUID NOT NULL,
  "school_id" UUID NOT NULL,
  "stat_date" DATE NOT NULL,
  "students" INTEGER NOT NULL,
  "attendance_rate" DECIMAL(5,4),
  "new_pages" DECIMAL(7,2) NOT NULL DEFAULT 0,
  "solid_pages" DECIMAL(7,2) NOT NULL DEFAULT 0,
  "review_success_rate" DECIMAL(5,4),
  CONSTRAINT "org_daily_stats_pkey" PRIMARY KEY ("school_id", "stat_date")
);
CREATE INDEX "org_daily_stats_organization_id_stat_date_idx" ON "org_daily_stats"("organization_id", "stat_date");
