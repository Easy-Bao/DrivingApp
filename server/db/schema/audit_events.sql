CREATE TABLE audit_events (
    id serial PRIMARY KEY,
    actor_id integer NOT NULL,
    action text NOT NULL,
    target_type text NOT NULL,
    target_id text,
    outcome text NOT NULL,
    request_id text NOT NULL UNIQUE,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT audit_events_actor_fk
        FOREIGN KEY (actor_id) REFERENCES users (id) ON DELETE RESTRICT
);

CREATE INDEX auditevent_actor_id_created_at
    ON audit_events (actor_id, created_at);

CREATE INDEX auditevent_created_at_id
    ON audit_events (created_at DESC, id DESC);
