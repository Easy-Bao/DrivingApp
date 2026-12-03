DROP INDEX IF EXISTS refreshsession_family_id;

ALTER TABLE refresh_sessions DROP COLUMN IF EXISTS family_id;
