CREATE TABLE driver_credit_accounts (
    driver_id integer PRIMARY KEY,
    balance bigint NOT NULL DEFAULT 0,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT driver_credit_accounts_driver_fk
        FOREIGN KEY (driver_id) REFERENCES users (id) ON DELETE CASCADE
);

CREATE TABLE driver_credit_entries (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    driver_id integer NOT NULL,
    kind text NOT NULL,
    amount bigint NOT NULL,
    balance_after bigint NOT NULL,
    ride_id integer,
    top_up_id bigint,
    idempotency_key text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT driver_credit_entries_idempotency_key_key UNIQUE (idempotency_key),
    CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN (
            'welcome',
            'booking_fee',
            'top_up',
            'cancellation_penalty',
            'booking_fee_refund',
            'cancellation_penalty_refund'
        )
    ),
    CONSTRAINT driver_credit_entries_amount_check CHECK (amount <> 0),
    CONSTRAINT driver_credit_entries_driver_fk
        FOREIGN KEY (driver_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT driver_credit_entries_ride_fk
        FOREIGN KEY (ride_id) REFERENCES rides (id) ON DELETE RESTRICT,
    CONSTRAINT driver_credit_entries_top_up_fk
        FOREIGN KEY (top_up_id) REFERENCES credit_top_ups (id)
);

CREATE INDEX driver_credit_entries_driver_id_idx
    ON driver_credit_entries (driver_id, id DESC);

CREATE INDEX driver_credit_entries_ride_id_idx
    ON driver_credit_entries (ride_id)
    WHERE ride_id IS NOT NULL;

CREATE INDEX driver_credit_entries_top_up_id_idx
    ON driver_credit_entries (top_up_id)
    WHERE top_up_id IS NOT NULL;
