DROP INDEX IF EXISTS driver_credit_entries_top_up_id_idx;

UPDATE driver_credit_accounts AS account
SET balance = account.balance - top_up.total,
    updated_at = CURRENT_TIMESTAMP
FROM (
    SELECT driver_id, sum(amount) AS total
    FROM driver_credit_entries
    WHERE kind = 'top_up'
    GROUP BY driver_id
) AS top_up
WHERE account.driver_id = top_up.driver_id;

DELETE FROM driver_credit_entries WHERE kind = 'top_up';

ALTER TABLE driver_credit_entries
    DROP CONSTRAINT IF EXISTS driver_credit_entries_kind_check,
    ADD CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN ('welcome', 'booking_fee')
    );

ALTER TABLE driver_credit_entries
    DROP CONSTRAINT IF EXISTS driver_credit_entries_top_up_fk,
    DROP COLUMN IF EXISTS top_up_id;

DROP TABLE IF EXISTS credit_top_ups;
DROP TABLE IF EXISTS credit_payment_settings;
