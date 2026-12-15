CREATE TABLE review_moderations (
    review_id integer PRIMARY KEY,
    reason text NOT NULL,
    hidden_by integer,
    hidden_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT review_moderations_reason_check CHECK (char_length(reason) BETWEEN 1 AND 500),
    CONSTRAINT review_moderations_review_fk
        FOREIGN KEY (review_id) REFERENCES reviews (id) ON DELETE CASCADE,
    CONSTRAINT review_moderations_admin_fk
        FOREIGN KEY (hidden_by) REFERENCES users (id) ON DELETE SET NULL
);
