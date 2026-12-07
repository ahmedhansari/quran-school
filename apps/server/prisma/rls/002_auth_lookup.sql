-- Cross-school lookups that authentication needs before any school is known.
-- They run as auth_lookup (NOLOGIN, BYPASSRLS) via SECURITY DEFINER and expose only what they must.
DO $$ BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_roles WHERE rolname = 'auth_lookup') THEN
    CREATE ROLE auth_lookup NOLOGIN BYPASSRLS;
  END IF;
END $$;

GRANT USAGE ON SCHEMA public TO auth_lookup;
GRANT SELECT ON memberships, schools, link_codes, setup_codes TO auth_lookup;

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

ALTER FUNCTION auth_memberships(uuid) OWNER TO auth_lookup;
ALTER FUNCTION auth_find_setup_code(text) OWNER TO auth_lookup;
ALTER FUNCTION auth_find_link_code(text) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION auth_memberships(uuid), auth_find_link_code(text), auth_find_setup_code(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION auth_memberships(uuid), auth_find_link_code(text), auth_find_setup_code(text) TO app_user;
GRANT SELECT, INSERT, DELETE ON login_attempts TO app_user;
