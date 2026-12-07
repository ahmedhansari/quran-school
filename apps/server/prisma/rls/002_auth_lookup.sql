-- Cross-school lookups that authentication needs before any school is known.
-- They run as auth_lookup (NOLOGIN, BYPASSRLS) via SECURITY DEFINER and expose only what they must.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'auth_lookup') THEN
    CREATE ROLE auth_lookup NOLOGIN BYPASSRLS;
  END IF;
END $$;

GRANT USAGE ON SCHEMA public TO auth_lookup;
GRANT SELECT ON memberships, schools, link_codes, setup_codes, students, halaqat TO auth_lookup;

CREATE OR REPLACE FUNCTION auth_memberships(uid uuid)
RETURNS TABLE (school_id uuid, school_name text, role role)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT m.school_id, s.name, m.role
  FROM memberships m JOIN schools s ON s.id = m.school_id
  WHERE m.user_id = uid AND m.status = 'active' AND s.status = 'active'
$f$;

CREATE OR REPLACE FUNCTION auth_find_link_code(h text)
RETURNS TABLE (id uuid, school_id uuid, guardian_phone text, student_ids uuid[], expires_at timestamptz, used_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT c.id, c.school_id, c.guardian_phone, c.student_ids, c.expires_at, c.used_at
  FROM link_codes c WHERE c.code_hash = h
$f$;

CREATE OR REPLACE FUNCTION auth_find_setup_code(h text)
RETURNS TABLE (id uuid, school_id uuid, user_id uuid, expires_at timestamptz, used_at timestamptz)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT c.id, c.school_id, c.user_id, c.expires_at, c.used_at FROM setup_codes c WHERE c.code_hash = h
$f$;

-- Supervising organizations see counts per school and nothing personal (T042).
CREATE OR REPLACE FUNCTION org_school_summary(org uuid)
RETURNS TABLE (school_id uuid, name text, status text, students int, halaqat int, teachers int)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT s.id, s.name, s.status::text,
    (SELECT count(*)::int FROM students st WHERE st.school_id = s.id),
    (SELECT count(*)::int FROM halaqat h WHERE h.school_id = s.id),
    (SELECT count(*)::int FROM memberships m WHERE m.school_id = s.id AND m.role = 'teacher' AND m.status = 'active')
  FROM schools s WHERE s.organization_id = org ORDER BY s.name
$f$;
ALTER FUNCTION org_school_summary(uuid) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION org_school_summary(uuid) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION org_school_summary(uuid) TO app_user;

ALTER FUNCTION auth_memberships(uuid) OWNER TO auth_lookup;
ALTER FUNCTION auth_find_setup_code(text) OWNER TO auth_lookup;
ALTER FUNCTION auth_find_link_code(text) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION auth_memberships(uuid), auth_find_link_code(text), auth_find_setup_code(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION auth_memberships(uuid), auth_find_link_code(text), auth_find_setup_code(text) TO app_user;
GRANT SELECT, INSERT, DELETE ON login_attempts TO app_user;
