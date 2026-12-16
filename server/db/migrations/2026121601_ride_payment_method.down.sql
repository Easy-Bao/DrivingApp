ALTER TABLE rides
    DROP CONSTRAINT IF EXISTS rides_payment_method_check,
    DROP COLUMN IF EXISTS payment_method;

ALTER TABLE bid_sessions
    DROP CONSTRAINT IF EXISTS bid_sessions_payment_method_check,
    DROP COLUMN IF EXISTS payment_method;
