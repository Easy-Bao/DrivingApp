CREATE TABLE lost_item_reports (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    ride_id integer NOT NULL,
    passenger_id integer NOT NULL,
    driver_id integer NOT NULL,
    description text NOT NULL,
    status text NOT NULL DEFAULT 'pending',
    driver_note text NOT NULL DEFAULT '',
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    responded_at timestamptz,
    CONSTRAINT lost_item_reports_ride_id_key UNIQUE (ride_id),
    CONSTRAINT lost_item_reports_status_check CHECK (
        status IN ('pending', 'found', 'not_found')
    ),
    CONSTRAINT lost_item_reports_description_length_check CHECK (
        char_length(description) BETWEEN 1 AND 500
    ),
    CONSTRAINT lost_item_reports_driver_note_length_check CHECK (
        char_length(driver_note) <= 300
    ),
    CONSTRAINT lost_item_reports_response_check CHECK (
        (status = 'pending') = (responded_at IS NULL)
    ),
    CONSTRAINT lost_item_reports_ride_id_fkey
        FOREIGN KEY (ride_id) REFERENCES rides (id) ON DELETE CASCADE,
    CONSTRAINT lost_item_reports_passenger_id_fkey
        FOREIGN KEY (passenger_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT lost_item_reports_driver_id_fkey
        FOREIGN KEY (driver_id) REFERENCES users (id) ON DELETE CASCADE
);

CREATE INDEX lost_item_reports_driver_pending_idx
    ON lost_item_reports (driver_id, created_at DESC)
    WHERE status = 'pending';
