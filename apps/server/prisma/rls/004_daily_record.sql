-- Daily record (spec 002): RLS for the new school-scoped tables, and append-only events.
-- Runs after 001 (which re-grants all privileges), so the REVOKE below always wins.

ALTER TABLE recitation_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE recitation_events FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON recitation_events;
CREATE POLICY school_isolation ON recitation_events
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE attendance_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE attendance_events FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON attendance_events;
CREATE POLICY school_isolation ON attendance_events
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE memorization_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE memorization_plans FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON memorization_plans;
CREATE POLICY school_isolation ON memorization_plans
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE student_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE student_progress FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON student_progress;
CREATE POLICY school_isolation ON student_progress
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE daily_school_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE daily_school_stats FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON daily_school_stats;
CREATE POLICY school_isolation ON daily_school_stats
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE sync_cursors ENABLE ROW LEVEL SECURITY;
ALTER TABLE sync_cursors FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON sync_cursors;
CREATE POLICY school_isolation ON sync_cursors
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE guardian_notification_prefs ENABLE ROW LEVEL SECURITY;
ALTER TABLE guardian_notification_prefs FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON guardian_notification_prefs;
CREATE POLICY school_isolation ON guardian_notification_prefs
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

-- Events are never edited or deleted. A correction is a new event.
REVOKE UPDATE, DELETE, TRUNCATE ON recitation_events, attendance_events FROM app_user;
