-- Staff attendance (spec 003, module 3): tenant isolation, and events that are never changed.
ALTER TABLE staff_attendance_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE staff_attendance_events FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON staff_attendance_events;
CREATE POLICY school_isolation ON staff_attendance_events
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
REVOKE UPDATE, DELETE, TRUNCATE ON staff_attendance_events FROM app_user;
