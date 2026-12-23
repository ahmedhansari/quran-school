ALTER TABLE sync_daily_stats ENABLE ROW LEVEL SECURITY;
ALTER TABLE sync_daily_stats FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON sync_daily_stats;
CREATE POLICY school_isolation ON sync_daily_stats
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
