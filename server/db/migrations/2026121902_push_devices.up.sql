CREATE TABLE push_devices (
    token text PRIMARY KEY,
    user_id integer NOT NULL,
    platform text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT push_devices_platform_check CHECK (platform IN ('android', 'ios')),
    CONSTRAINT push_devices_token_length_check CHECK (char_length(token) BETWEEN 1 AND 4096),
    CONSTRAINT push_devices_user_fk
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);

CREATE INDEX push_devices_user_id_updated_at_idx
    ON push_devices (user_id, updated_at DESC);
