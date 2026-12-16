ALTER TABLE bid_sessions
    ADD COLUMN payment_method text NOT NULL DEFAULT 'cash',
    ADD CONSTRAINT bid_sessions_payment_method_check CHECK (payment_method IN ('cash'));

ALTER TABLE rides
    ADD COLUMN payment_method text NOT NULL DEFAULT 'cash',
    ADD CONSTRAINT rides_payment_method_check CHECK (payment_method IN ('cash'));
