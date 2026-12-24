CREATE TABLE bid_sessions (
    id serial PRIMARY KEY,
    booking_reference text NOT NULL DEFAULT allocate_booking_reference(),
    passenger_id integer NOT NULL,
    ride_type text NOT NULL DEFAULT 'Solo Ride',
    pickup_latitude double precision NOT NULL,
    pickup_longitude double precision NOT NULL,
    pickup_name text NOT NULL,
    dropoff_latitude double precision NOT NULL,
    dropoff_longitude double precision NOT NULL,
    dropoff_name text NOT NULL,
    passenger_note text,
    distance_km double precision NOT NULL,
    duration_minutes double precision NOT NULL,
    offered_fare bigint NOT NULL,
    status text NOT NULL DEFAULT 'open',
    target_driver_id integer,
    accepted_driver_id integer,
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    fare_discount text,
    payment_method text NOT NULL DEFAULT 'cash',
    passenger_count integer NOT NULL DEFAULT 1,
    CONSTRAINT bid_sessions_booking_reference_key UNIQUE (booking_reference),
    CONSTRAINT bid_sessions_id_booking_reference_key UNIQUE (id, booking_reference),
    CONSTRAINT bid_sessions_booking_reference_fkey
        FOREIGN KEY (booking_reference) REFERENCES booking_references (reference),
    CONSTRAINT bid_sessions_status_check
        CHECK (status IN ('open', 'accepted', 'cancelled', 'expired', 'declined')),
    CONSTRAINT bid_sessions_offer_check CHECK (offered_fare >= 0),
    CONSTRAINT bid_sessions_fare_discount_check
        CHECK (fare_discount IS NULL OR fare_discount IN ('student', 'senior', 'pwd')),
    CONSTRAINT bid_sessions_payment_method_check CHECK (payment_method IN ('cash')),
    CONSTRAINT bid_sessions_passenger_count_check CHECK (passenger_count BETWEEN 1 AND 5),
    CONSTRAINT bid_sessions_route_metrics_check CHECK (distance_km >= 0 AND duration_minutes >= 0),
    CONSTRAINT bid_sessions_text_lengths_check CHECK (
        char_length(pickup_name) <= 255
        AND char_length(dropoff_name) <= 255
        AND (passenger_note IS NULL OR char_length(passenger_note) <= 500)
    ),
    CONSTRAINT bid_sessions_coordinates_check CHECK (
        pickup_latitude BETWEEN -90 AND 90
        AND pickup_longitude BETWEEN -180 AND 180
        AND dropoff_latitude BETWEEN -90 AND 90
        AND dropoff_longitude BETWEEN -180 AND 180
    ),
    CONSTRAINT bid_sessions_pickup_dropoff_different_check CHECK (
        (pickup_latitude IS DISTINCT FROM dropoff_latitude)
        OR (pickup_longitude IS DISTINCT FROM dropoff_longitude)
    ),
    CONSTRAINT bid_sessions_passenger_fk
        FOREIGN KEY (passenger_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT bid_sessions_target_driver_fk
        FOREIGN KEY (target_driver_id) REFERENCES users (id) ON DELETE RESTRICT,
    CONSTRAINT bid_sessions_accepted_driver_fk
        FOREIGN KEY (accepted_driver_id) REFERENCES users (id) ON DELETE RESTRICT
);

CREATE INDEX bid_sessions_open_expiry_id_idx
    ON bid_sessions (expires_at, id) WHERE status = 'open';

CREATE INDEX bid_sessions_target_driver_created_idx
    ON bid_sessions (target_driver_id, created_at)
    WHERE target_driver_id IS NOT NULL;

CREATE INDEX bid_sessions_created_at_id_idx
    ON bid_sessions (created_at DESC, id DESC);

CREATE INDEX bidsession_accepted_driver_id_idx
    ON bid_sessions (accepted_driver_id)
    WHERE accepted_driver_id IS NOT NULL;

CREATE UNIQUE INDEX bidsession_passenger_id
    ON bid_sessions (passenger_id)
    WHERE status = 'open';
