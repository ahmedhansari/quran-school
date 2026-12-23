-- Exams (spec 003, module 1). Runs after 001, which re-grants everything, so the REVOKE below wins.
ALTER TABLE exam_assignments ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_assignments FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON exam_assignments;
CREATE POLICY school_isolation ON exam_assignments
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE exam_results ENABLE ROW LEVEL SECURITY;
ALTER TABLE exam_results FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON exam_results;
CREATE POLICY school_isolation ON exam_results
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

REVOKE UPDATE, DELETE, TRUNCATE ON exam_results FROM app_user;
