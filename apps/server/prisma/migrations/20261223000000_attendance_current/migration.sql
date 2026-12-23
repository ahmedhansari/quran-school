-- Additive: the standing status per (student, date, session) is the event with the latest recorded_at.
-- security_invoker so that the row level security of attendance_events applies to whoever reads the view.
CREATE VIEW "attendance_current" WITH (security_invoker = true) AS
SELECT DISTINCT ON ("school_id", "student_id", "session_date", "session_slot")
       "id", "school_id", "student_id", "halaqa_id", "session_date", "session_slot", "status", "recorded_at"
  FROM "attendance_events"
 ORDER BY "school_id", "student_id", "session_date", "session_slot", "recorded_at" DESC, "id" DESC;
