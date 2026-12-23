-- Transfers (spec 003, module 8). The table has no single school: a row belongs to the school the student leaves
-- and, once claimed, to the one that receives them. Nothing else crosses schools. Two narrow functions do the
-- steps one school cannot do under its own scope, and each checks the caller's school itself.
ALTER TABLE transfer_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE transfer_requests FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON transfer_requests;
CREATE POLICY school_isolation ON transfer_requests
  USING (from_school_id = app_school_id() OR to_school_id = app_school_id())
  WITH CHECK (from_school_id = app_school_id() OR to_school_id = app_school_id());
REVOKE DELETE, TRUNCATE ON transfer_requests FROM app_user;

GRANT SELECT, UPDATE ON transfer_requests TO auth_lookup;
GRANT SELECT ON enrollments TO auth_lookup;
GRANT UPDATE (to_date) ON enrollments TO auth_lookup;
GRANT UPDATE (status) ON students TO auth_lookup;

-- The receiving school presents the guardian's code. It cannot see the row before that, so the claim is a function.
CREATE OR REPLACE FUNCTION transfer_claim(h text)
RETURNS TABLE (id uuid)
LANGUAGE sql VOLATILE SECURITY DEFINER SET search_path = public AS $f$
  UPDATE transfer_requests r
     SET to_school_id = app_school_id(), status = 'claimed'
   WHERE r.code_hash = h AND r.status = 'offered' AND r.expires_at > now()
     AND app_school_id() IS NOT NULL AND r.from_school_id <> app_school_id()
  RETURNING r.id
$f$;

-- When the receiving school completes, the student leaves the origin school: enrolments end, status becomes transferred.
CREATE OR REPLACE FUNCTION transfer_release_source(p_id uuid)
RETURNS boolean
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $f$
DECLARE r transfer_requests%ROWTYPE;
BEGIN
  SELECT * INTO r FROM transfer_requests WHERE id = p_id AND status = 'ready' AND to_school_id = app_school_id() FOR UPDATE;
  IF NOT FOUND THEN RETURN false; END IF;
  UPDATE enrollments SET to_date = CURRENT_DATE WHERE student_id = r.from_student_id AND to_date IS NULL;
  UPDATE students SET status = 'transferred' WHERE id = r.from_student_id AND school_id = r.from_school_id;
  RETURN true;
END
$f$;

ALTER FUNCTION transfer_claim(text) OWNER TO auth_lookup;
ALTER FUNCTION transfer_release_source(uuid) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION transfer_claim(text), transfer_release_source(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION transfer_claim(text), transfer_release_source(uuid) TO app_user;
