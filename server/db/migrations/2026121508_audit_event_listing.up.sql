CREATE INDEX IF NOT EXISTS auditevent_created_at_id
    ON audit_events (created_at DESC, id DESC);
