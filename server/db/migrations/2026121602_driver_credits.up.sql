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
    idempotency_key text NOT NULL,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT driver_credit_entries_idempotency_key_key UNIQUE (idempotency_key),
    CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN ('welcome', 'booking_fee')
    ),
    CONSTRAINT driver_credit_entries_amount_check CHECK (amount <> 0),
    CONSTRAINT driver_credit_entries_driver_fk
        FOREIGN KEY (driver_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT driver_credit_entries_ride_fk
        FOREIGN KEY (ride_id) REFERENCES rides (id) ON DELETE RESTRICT
);

CREATE INDEX driver_credit_entries_driver_id_idx
    ON driver_credit_entries (driver_id, id DESC);

CREATE INDEX driver_credit_entries_ride_id_idx
    ON driver_credit_entries (ride_id)
    WHERE ride_id IS NOT NULL;

INSERT INTO driver_credit_accounts (driver_id, balance)
SELECT account.id, 100
FROM users AS account
WHERE account.role = 'driver'
  AND account.account_status <> 'deleted';

INSERT INTO driver_credit_entries (driver_id, kind, amount, balance_after, idempotency_key)
SELECT credit.driver_id, 'welcome', 100, 100, 'driver:' || credit.driver_id || ':welcome'
FROM driver_credit_accounts AS credit;
