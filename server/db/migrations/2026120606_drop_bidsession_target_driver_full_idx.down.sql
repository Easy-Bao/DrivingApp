CREATE INDEX CONCURRENTLY IF NOT EXISTS bidsession_target_driver_id_created_at
    ON bid_sessions (target_driver_id, created_at);
