-- Waiting list (spec 003, module 7): tenant isolation. Requests are kept with their status, never deleted.
ALTER TABLE waiting_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE waiting_requests FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON waiting_requests;
CREATE POLICY school_isolation ON waiting_requests
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
REVOKE DELETE, TRUNCATE ON waiting_requests FROM app_user;
