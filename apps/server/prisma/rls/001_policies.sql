-- RLS for every school-scoped table. Idempotent: safe to re-run after each migration.
-- The app connects as app_user (no BYPASSRLS). Unset/empty app.school_id => zero rows (fail closed).

CREATE OR REPLACE FUNCTION app_school_id() RETURNS uuid LANGUAGE sql STABLE AS $f$
  SELECT NULLIF(current_setting('app.school_id', true), '')::uuid
$f$;

ALTER TABLE memberships ENABLE ROW LEVEL SECURITY;
ALTER TABLE memberships FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON memberships;
CREATE POLICY school_isolation ON memberships
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE students ENABLE ROW LEVEL SECURITY;
ALTER TABLE students FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON students;
CREATE POLICY school_isolation ON students
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE guardian_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE guardian_links FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON guardian_links;
CREATE POLICY school_isolation ON guardian_links
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE link_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE link_codes FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON link_codes;
CREATE POLICY school_isolation ON link_codes
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE halaqat ENABLE ROW LEVEL SECURITY;
ALTER TABLE halaqat FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON halaqat;
CREATE POLICY school_isolation ON halaqat
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE halaqa_teachers ENABLE ROW LEVEL SECURITY;
ALTER TABLE halaqa_teachers FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON halaqa_teachers;
CREATE POLICY school_isolation ON halaqa_teachers
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE sections ENABLE ROW LEVEL SECURITY;
ALTER TABLE sections FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON sections;
CREATE POLICY school_isolation ON sections
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE enrollments ENABLE ROW LEVEL SECURITY;
ALTER TABLE enrollments FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON enrollments;
CREATE POLICY school_isolation ON enrollments
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE feature_flags ENABLE ROW LEVEL SECURITY;
ALTER TABLE feature_flags FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON feature_flags;
CREATE POLICY school_isolation ON feature_flags
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE imports ENABLE ROW LEVEL SECURITY;
ALTER TABLE imports FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON imports;
CREATE POLICY school_isolation ON imports
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE exports ENABLE ROW LEVEL SECURITY;
ALTER TABLE exports FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON exports;
CREATE POLICY school_isolation ON exports
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE access_grants ENABLE ROW LEVEL SECURITY;
ALTER TABLE access_grants FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON access_grants;
CREATE POLICY school_isolation ON access_grants
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE setup_codes ENABLE ROW LEVEL SECURITY;
ALTER TABLE setup_codes FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON setup_codes;
CREATE POLICY school_isolation ON setup_codes
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE schools ENABLE ROW LEVEL SECURITY;
ALTER TABLE schools FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON schools;
CREATE POLICY school_isolation ON schools
  USING (id = app_school_id())
  WITH CHECK (id = app_school_id());

ALTER TABLE audit_log ENABLE ROW LEVEL SECURITY;
ALTER TABLE audit_log FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON audit_log;
CREATE POLICY school_isolation ON audit_log
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id() OR school_id IS NULL);

-- Privileges: reference data is read-only for the app; audit log is append-only.
GRANT USAGE ON SCHEMA public TO app_user;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public TO app_user;
GRANT USAGE, SELECT ON ALL SEQUENCES IN SCHEMA public TO app_user;
REVOKE INSERT, UPDATE, DELETE ON mushaf_editions, surahs, ayah_pages, edition_surahs, edition_juz_starts, ayah_lines, page_lines, edition_divisions FROM app_user;
REVOKE UPDATE, DELETE ON audit_log FROM app_user;
GRANT EXECUTE ON FUNCTION app_school_id() TO app_user;
