-- Lets refresh session cleanup find revoked sessions without scanning by expiry.
CREATE INDEX CONCURRENTLY IF NOT EXISTS refresh_sessions_revoked_at_idx
    ON refresh_sessions (revoked_at)
    WHERE revoked_at IS NOT NULL;
