CREATE TABLE refresh_sessions (
    id serial PRIMARY KEY,
    user_id integer NOT NULL,
    token_hash varchar(64) NOT NULL UNIQUE,
    expires_at timestamptz NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    last_used_at timestamptz,
    revoked_at timestamptz,
    rotation_grace_until timestamptz,
    family_id uuid NOT NULL DEFAULT gen_random_uuid(),
    CONSTRAINT refresh_sessions_user_fk
        FOREIGN KEY (user_id) REFERENCES users (id) ON DELETE CASCADE
);

CREATE INDEX refreshsession_user_id_expires_at
    ON refresh_sessions (user_id, expires_at);

CREATE INDEX refreshsession_expires_at_revoked_at
    ON refresh_sessions (expires_at, revoked_at);

CREATE INDEX refresh_sessions_revoked_at_idx
    ON refresh_sessions (revoked_at)
    WHERE revoked_at IS NOT NULL;

CREATE INDEX refreshsession_family_id
    ON refresh_sessions (family_id);
