ALTER TABLE rides
    DROP CONSTRAINT IF EXISTS rides_passenger_count_check,
    DROP COLUMN IF EXISTS passenger_count;

ALTER TABLE bid_sessions
    DROP CONSTRAINT IF EXISTS bid_sessions_passenger_count_check,
    DROP COLUMN IF EXISTS passenger_count;
