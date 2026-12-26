ALTER TABLE credit_top_ups
    ADD COLUMN price_amount bigint,
    ADD COLUMN commission_amount bigint;

UPDATE credit_top_ups
SET price_amount = amount * 100,
    commission_amount = 0;

ALTER TABLE credit_top_ups
    ALTER COLUMN price_amount SET NOT NULL,
    ALTER COLUMN commission_amount SET NOT NULL,
    ADD CONSTRAINT credit_top_ups_price_check CHECK (
        price_amount > 0
        AND commission_amount >= 0
        AND commission_amount < price_amount
    );
