-- Storage cleanup runs across schools, so it goes through SECURITY DEFINER functions owned by auth_lookup.
-- They expose only file keys of files that are past retention, and may only blank the file key.
GRANT SELECT ON exports, imports TO auth_lookup;
GRANT UPDATE (file_key) ON exports, imports TO auth_lookup;

CREATE OR REPLACE FUNCTION storage_cleanup_candidates(now_ts timestamptz, import_retention interval)
RETURNS TABLE (kind text, id uuid, file_key text)
LANGUAGE sql STABLE SECURITY DEFINER SET search_path = public AS $f$
  SELECT 'export'::text, e.id, e.file_key FROM exports e
   WHERE e.file_key IS NOT NULL AND e.expires_at IS NOT NULL AND e.expires_at < now_ts
  UNION ALL
  SELECT 'import'::text, i.id, i.file_key FROM imports i
   WHERE i.file_key NOT IN ('pending', 'deleted') AND i.created_at < now_ts - import_retention
$f$;

CREATE OR REPLACE FUNCTION storage_mark_cleaned(k text, ids uuid[])
RETURNS int
LANGUAGE plpgsql SECURITY DEFINER SET search_path = public AS $f$
DECLARE n int;
BEGIN
  IF k = 'export' THEN
    UPDATE exports SET file_key = NULL WHERE id = ANY(ids);
  ELSIF k = 'import' THEN
    UPDATE imports SET file_key = 'deleted' WHERE id = ANY(ids);
  ELSE
    RAISE EXCEPTION 'unknown kind %', k;
  END IF;
  GET DIAGNOSTICS n = ROW_COUNT;
  RETURN n;
END $f$;

ALTER FUNCTION storage_cleanup_candidates(timestamptz, interval) OWNER TO auth_lookup;
ALTER FUNCTION storage_mark_cleaned(text, uuid[]) OWNER TO auth_lookup;
REVOKE ALL ON FUNCTION storage_cleanup_candidates(timestamptz, interval), storage_mark_cleaned(text, uuid[]) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION storage_cleanup_candidates(timestamptz, interval), storage_mark_cleaned(text, uuid[]) TO app_user;
