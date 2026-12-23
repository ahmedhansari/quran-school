DROP TABLE IF EXISTS "message_reads";
DROP TABLE IF EXISTS "messages";
DROP TABLE IF EXISTS "message_threads";
ALTER TABLE "schools" DROP COLUMN IF EXISTS "messaging_hours_end";
ALTER TABLE "schools" DROP COLUMN IF EXISTS "messaging_hours_start";
