UPDATE driver_credit_accounts AS account
SET balance = account.balance - cancellation.total,
    updated_at = CURRENT_TIMESTAMP
FROM (
    SELECT driver_id, sum(amount) AS total
    FROM driver_credit_entries
    WHERE kind IN ('cancellation_penalty', 'booking_fee_refund', 'cancellation_penalty_refund')
    GROUP BY driver_id
) AS cancellation
WHERE account.driver_id = cancellation.driver_id;

DELETE FROM driver_credit_entries
WHERE kind IN ('cancellation_penalty', 'booking_fee_refund', 'cancellation_penalty_refund');

ALTER TABLE driver_credit_entries
    DROP CONSTRAINT IF EXISTS driver_credit_entries_kind_check,
    ADD CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN ('welcome', 'booking_fee', 'top_up')
    );
