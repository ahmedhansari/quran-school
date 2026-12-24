-- Teacher notes (spec 003, module 4). Rows are only ever inserted, and `audio_deleted_at` is set once by the
-- retention job; so UPDATE stays allowed on that table, DELETE does not.
ALTER TABLE teacher_notes ENABLE ROW LEVEL SECURITY;
ALTER TABLE teacher_notes FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON teacher_notes;
CREATE POLICY school_isolation ON teacher_notes
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
REVOKE DELETE, TRUNCATE ON teacher_notes FROM app_user;
