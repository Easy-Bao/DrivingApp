CREATE TABLE ride_settlements (
    id serial PRIMARY KEY,
    ride_id integer NOT NULL,
    gross_fare bigint NOT NULL,
    commission_bps integer,
    commission_amount bigint NOT NULL DEFAULT 0,
    driver_payout_amount bigint NOT NULL DEFAULT 0,
    payment_status text NOT NULL DEFAULT 'unpaid',
    cash_received_at timestamptz,
    cash_received_amount bigint NOT NULL DEFAULT 0,
    cash_change_amount bigint NOT NULL DEFAULT 0,
    cash_outcome text NOT NULL DEFAULT 'unpaid',
    settled_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT ride_settlements_money_check CHECK (
        gross_fare >= 0
        AND commission_amount >= 0
        AND driver_payout_amount >= 0
    ),
    CONSTRAINT ride_settlements_cash_amounts_check CHECK (
        cash_received_amount >= 0
        AND cash_change_amount >= 0
        AND cash_change_amount <= cash_received_amount
    ),
    CONSTRAINT ride_settlements_cash_outcome_check CHECK (
        cash_outcome IN ('paid', 'partial', 'refused', 'unpaid', 'disputed')
    ),
    CONSTRAINT ride_settlements_payment_status_check CHECK (
        payment_status IN ('unpaid', 'paid')
    ),
    CONSTRAINT ride_settlements_ride_fk
        FOREIGN KEY (ride_id) REFERENCES rides (id) ON DELETE RESTRICT
);

ALTER TABLE ride_settlements
    ADD CONSTRAINT ride_settlements_commission_range_check CHECK (
        commission_bps BETWEEN 0 AND 10000
    ) NOT VALID,
    ADD CONSTRAINT ride_settlements_payment_outcome_check CHECK (
        (payment_status = 'paid') = (cash_outcome = 'paid')
    ) NOT VALID,
    ADD CONSTRAINT ride_settlements_cash_collection_check CHECK (
        CASE cash_outcome
            WHEN 'paid' THEN gross_fare > 0
                AND cash_received_amount - cash_change_amount = gross_fare
            WHEN 'partial' THEN cash_change_amount = 0
                AND cash_received_amount > 0 AND cash_received_amount < gross_fare
            WHEN 'unpaid' THEN cash_received_amount = cash_change_amount
            WHEN 'refused' THEN cash_received_amount = cash_change_amount
            ELSE true
        END
    ) NOT VALID;

CREATE UNIQUE INDEX ridesettlement_ride_id
    ON ride_settlements (ride_id);

CREATE INDEX ridesettlement_created_at_id
    ON ride_settlements (created_at DESC, id DESC);
