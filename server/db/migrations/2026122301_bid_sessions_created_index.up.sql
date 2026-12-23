CREATE INDEX bid_sessions_created_at_id_idx
    ON bid_sessions (created_at DESC, id DESC);
