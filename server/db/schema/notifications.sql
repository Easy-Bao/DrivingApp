CREATE TABLE notifications (
    id serial PRIMARY KEY,
    user_id integer NOT NULL,
    type text NOT NULL DEFAULT 'general',
    title text NOT NULL,
    body text NOT NULL,
    is_read boolean NOT NULL DEFAULT false,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    pushed_at timestamptz,
    CONSTRAINT notifications_user_fk
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);

CREATE INDEX notifications_user_id_id_desc_idx
    ON notifications (user_id, id DESC);

CREATE INDEX notifications_user_unread_idx
    ON notifications (user_id)
    WHERE is_read = false;

CREATE INDEX notifications_unpushed_idx
    ON notifications (id)
    WHERE pushed_at IS NULL;
