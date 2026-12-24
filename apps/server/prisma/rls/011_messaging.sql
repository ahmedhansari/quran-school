-- Messaging (spec 003, module 6): tenant isolation. Messages and threads are never changed or deleted.
ALTER TABLE message_threads ENABLE ROW LEVEL SECURITY;
ALTER TABLE message_threads FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON message_threads;
CREATE POLICY school_isolation ON message_threads
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
ALTER TABLE messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE messages FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON messages;
CREATE POLICY school_isolation ON messages
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
ALTER TABLE message_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE message_reads FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON message_reads;
CREATE POLICY school_isolation ON message_reads
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
REVOKE UPDATE, DELETE, TRUNCATE ON messages, message_threads FROM app_user;
REVOKE DELETE, TRUNCATE ON message_reads FROM app_user;
