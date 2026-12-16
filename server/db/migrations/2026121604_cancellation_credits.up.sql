ALTER TABLE driver_credit_entries
    DROP CONSTRAINT IF EXISTS driver_credit_entries_kind_check,
    ADD CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN (
            'welcome',
            'booking_fee',
            'top_up',
            'cancellation_penalty',
            'booking_fee_refund',
            'cancellation_penalty_refund'
        )
    );
