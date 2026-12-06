-- Acceptance already serializes on the session row; this makes a second
-- accepted offer for one session impossible even if that path changes.
CREATE UNIQUE INDEX CONCURRENTLY IF NOT EXISTS bid_offers_one_accepted_per_session_uidx
    ON bid_offers (session_id)
    WHERE status = 'accepted';
