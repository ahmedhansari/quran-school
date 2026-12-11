-- Rollback: additive migration. This DELETES all recorded recitations and attendance: take a backup first.
DROP TABLE IF EXISTS "guardian_notification_prefs";
DROP TABLE IF EXISTS "sync_cursors";
DROP TABLE IF EXISTS "daily_school_stats";
DROP TABLE IF EXISTS "student_progress";
DROP TABLE IF EXISTS "memorization_plans";
DROP TABLE IF EXISTS "attendance_events";
DROP TABLE IF EXISTS "recitation_events";
DROP TYPE IF EXISTS "notification_channel";
DROP TYPE IF EXISTS "notification_frequency";
DROP TYPE IF EXISTS "plan_direction";
DROP TYPE IF EXISTS "attendance_status";
DROP TYPE IF EXISTS "recitation_type";
