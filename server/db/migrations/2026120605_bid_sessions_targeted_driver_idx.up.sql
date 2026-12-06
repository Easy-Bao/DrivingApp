-- Broadcast sessions have no target driver and never need this index.
CREATE INDEX CONCURRENTLY IF NOT EXISTS bid_sessions_target_driver_created_idx
    ON bid_sessions (target_driver_id, created_at)
    WHERE target_driver_id IS NOT NULL;
