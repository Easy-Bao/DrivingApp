ALTER TABLE bid_sessions
    ADD COLUMN passenger_count integer NOT NULL DEFAULT 1,
    ADD CONSTRAINT bid_sessions_passenger_count_check CHECK (passenger_count BETWEEN 1 AND 5);

ALTER TABLE rides
    ADD COLUMN passenger_count integer NOT NULL DEFAULT 1,
    ADD CONSTRAINT rides_passenger_count_check CHECK (passenger_count BETWEEN 1 AND 5);
