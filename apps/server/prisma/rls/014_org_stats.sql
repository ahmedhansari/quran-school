-- Organisation statistics (spec 003, module 9). The table spans schools, so the app user cannot touch it:
-- two definer functions fill it from the nightly school tables and read it back for one organisation.
GRANT SELECT, INSERT, UPDATE ON org_daily_stats TO auth_lookup;
GRANT SELECT ON daily_school_stats, feature_flags TO auth_lookup;
REVOKE ALL ON org_daily_stats FROM app_user;

CREATE OR REPLACE FUNCTION org_stats_collect(p_date date)
RETURNS integer
LANGUAGE plpgsql VOLATILE SECURITY DEFINER SET search_path = public AS $f$
DECLARE n integer;
BEGIN
  INSERT INTO org_daily_stats (organization_id, school_id, stat_date, students, attendance_rate, new_pages, solid_pages, review_success_rate)
  SELECT s.organization_id, s.id, p_date,
         (SELECT count(*)::int FROM students st WHERE st.school_id = s.id AND st.status = 'active'),
         d.attendance_rate, COALESCE(d.new_pages, 0), COALESCE(d.solid_pages, 0), d.review_success_rate
    FROM schools s
    LEFT JOIN daily_school_stats d ON d.school_id = s.id AND d.stat_date = p_date AND d.halaqa_id IS NULL
   WHERE s.organization_id IS NOT NULL
  ON CONFLICT (school_id, stat_date) DO UPDATE
     SET organization_id = EXCLUDED.organization_id, students = EXCLUDED.students, attendance_rate = EXCLUDED.attendance_rate,
         new_pages = EXCLUDED.new_pages, solid_pages = EXCLUDED.solid_pages, review_success_rate = EXCLUDED.review_success_rate;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END
$f$;

-- Only schools that are in the organisation today AND have switched the module on appear; history stays in the table.
CREATE OR REPLACE FUNCTION org_stats_report(org uuid, p_from date, p_to date)
RETURNS TABLE (school_id uuid, name text, students int, attendance_rate numeric, new_pages numeric, solid_pages numeric, review_success_rate numeric)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT s.id, s.name,
         (array_agg(o.students ORDER BY o.stat_date DESC))[1],
         round(avg(o.attendance_rate), 4),
         sum(o.new_pages),
         (array_agg(o.solid_pages ORDER BY o.stat_date DESC))[1],
         round(avg(o.review_success_rate), 4)
    FROM org_daily_stats o
    JOIN schools s ON s.id = o.school_id AND s.organization_id = org
    JOIN feature_flags f ON f.school_id = s.id AND f.feature = 'org_stats' AND f.enabled
   WHERE o.stat_date BETWEEN p_from AND p_to
   GROUP BY s.id, s.name
   ORDER BY s.name, s.id
$f$;

ALTER FUNCTION org_stats_collect(date) OWNER TO auth_lookup;
ALTER FUNCTION org_stats_report(uuid, date, date) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION org_stats_collect(date), org_stats_report(uuid, date, date) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION org_stats_collect(date), org_stats_report(uuid, date, date) TO app_user;
