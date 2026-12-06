CREATE INDEX CONCURRENTLY IF NOT EXISTS rides_waiting_until_idx
    ON rides (status, waiting_until)
    WHERE status = 'arrived';
