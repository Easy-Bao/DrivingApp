CREATE TABLE announcements (
    id integer GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    audience text NOT NULL,
    title text NOT NULL,
    body text NOT NULL,
    recipient_count integer NOT NULL,
    sent_by integer,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT announcements_audience_check CHECK (audience IN ('drivers', 'riders', 'everyone')),
    CONSTRAINT announcements_title_check CHECK (char_length(title) BETWEEN 1 AND 80),
    CONSTRAINT announcements_body_check CHECK (char_length(body) BETWEEN 1 AND 500),
    CONSTRAINT announcements_recipient_count_check CHECK (recipient_count > 0),
    CONSTRAINT announcements_admin_fk
        FOREIGN KEY (sent_by) REFERENCES users (id) ON DELETE SET NULL
);

CREATE INDEX announcements_created_at_id_idx
    ON announcements (created_at DESC, id DESC);
