ALTER TABLE bid_sessions
    ADD COLUMN IF NOT EXISTS fare_discount text,
    ADD CONSTRAINT bid_sessions_fare_discount_check
        CHECK (fare_discount IS NULL OR fare_discount IN ('student', 'senior', 'pwd'));
