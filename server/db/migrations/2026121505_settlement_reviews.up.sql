CREATE TABLE ride_settlement_reviews (
    settlement_id integer PRIMARY KEY,
    resolution text NOT NULL,
    note text NOT NULL,
    reviewed_by integer,
    reviewed_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ride_settlement_reviews_resolution_check CHECK (resolution IN ('reconciled', 'waived')),
    CONSTRAINT ride_settlement_reviews_note_check CHECK (char_length(note) BETWEEN 1 AND 1000),
    CONSTRAINT ride_settlement_reviews_settlement_fk
        FOREIGN KEY (settlement_id) REFERENCES ride_settlements (id) ON DELETE CASCADE,
    CONSTRAINT ride_settlement_reviews_admin_fk
        FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL
);
