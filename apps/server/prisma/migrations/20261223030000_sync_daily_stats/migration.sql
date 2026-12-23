-- Additive: how many records each school sent per day and how many the server refused (SC-013).
CREATE TABLE "sync_daily_stats" (
  "school_id" UUID NOT NULL,
  "day" DATE NOT NULL,
  "events" INTEGER NOT NULL DEFAULT 0,
  "rejected" INTEGER NOT NULL DEFAULT 0,
  CONSTRAINT "sync_daily_stats_pkey" PRIMARY KEY ("school_id", "day")
);
