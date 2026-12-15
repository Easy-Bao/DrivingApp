CREATE TABLE ride_report_reviews (
    report_id integer PRIMARY KEY,
    note text NOT NULL,
    reviewed_by integer,
    reviewed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ride_report_reviews_note_check CHECK (char_length(note) BETWEEN 1 AND 1000),
    CONSTRAINT ride_report_reviews_report_fk
        FOREIGN KEY (report_id) REFERENCES ride_reports (id) ON DELETE CASCADE,
    CONSTRAINT ride_report_reviews_admin_fk
        FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL
);

CREATE TABLE ride_emergency_reviews (
    event_id bigint PRIMARY KEY,
    summary text NOT NULL,
    resolved_by integer,
    resolved_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ride_emergency_reviews_summary_check CHECK (char_length(summary) BETWEEN 1 AND 1000),
    CONSTRAINT ride_emergency_reviews_event_fk
        FOREIGN KEY (event_id) REFERENCES ride_events (id) ON DELETE CASCADE,
    CONSTRAINT ride_emergency_reviews_admin_fk
        FOREIGN KEY (resolved_by) REFERENCES users (id) ON DELETE SET NULL
);

CREATE INDEX ride_events_emergency_created_at
    ON ride_events (created_at DESC, id DESC)
    WHERE event_type = 'ride.emergency_stopped';
