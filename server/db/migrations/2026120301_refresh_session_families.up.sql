ALTER TABLE refresh_sessions
    ADD COLUMN family_id uuid NOT NULL DEFAULT gen_random_uuid();

CREATE INDEX refreshsession_family_id
    ON refresh_sessions (family_id);
