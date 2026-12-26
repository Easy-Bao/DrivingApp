ALTER TABLE credit_top_ups
    DROP CONSTRAINT IF EXISTS credit_top_ups_price_check,
    DROP COLUMN IF EXISTS commission_amount,
    DROP COLUMN IF EXISTS price_amount;
