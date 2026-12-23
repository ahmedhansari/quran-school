ALTER TABLE notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE notifications FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON notifications;
CREATE POLICY school_isolation ON notifications
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

-- Timed jobs run across schools. This exposes only what is needed to know which school is due; all reading and
-- writing of school data then happens inside that school's own scope.
GRANT SELECT ON schools TO auth_lookup;
CREATE OR REPLACE FUNCTION job_schools()
RETURNS TABLE (id uuid)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT s.id FROM schools s WHERE s.status = 'active'
$f$;
ALTER FUNCTION job_schools() OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION job_schools() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION job_schools() TO app_user;
