-- External notifications (spec 003, module 5): tenant isolation. Messages are never deleted.
ALTER TABLE guardian_channel_consents ENABLE ROW LEVEL SECURITY;
ALTER TABLE guardian_channel_consents FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON guardian_channel_consents;
CREATE POLICY school_isolation ON guardian_channel_consents
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());

ALTER TABLE outbound_messages ENABLE ROW LEVEL SECURITY;
ALTER TABLE outbound_messages FORCE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS school_isolation ON outbound_messages;
CREATE POLICY school_isolation ON outbound_messages
  USING (school_id = app_school_id())
  WITH CHECK (school_id = app_school_id());
REVOKE DELETE, TRUNCATE ON outbound_messages FROM app_user;
