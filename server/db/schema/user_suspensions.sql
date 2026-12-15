CREATE TABLE user_suspensions (
    user_id integer PRIMARY KEY,
    reason text NOT NULL,
    suspended_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    suspended_by integer,
    CONSTRAINT user_suspensions_reason_check CHECK (char_length(reason) BETWEEN 1 AND 500),
    CONSTRAINT user_suspensions_user_fk
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT user_suspensions_admin_fk
        FOREIGN KEY (suspended_by) REFERENCES users (id) ON DELETE SET NULL
);
