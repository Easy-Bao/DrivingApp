CREATE TABLE credit_payment_settings (
    id smallint PRIMARY KEY DEFAULT 1,
    bank_name text NOT NULL,
    account_name text NOT NULL,
    account_number text NOT NULL,
    qr_storage_key text NOT NULL,
    qr_content_type text NOT NULL,
    updated_by integer,
    updated_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT credit_payment_settings_single_row_check CHECK (id = 1),
    CONSTRAINT credit_payment_settings_bank_name_check CHECK (
        length(btrim(bank_name)) BETWEEN 1 AND 80
    ),
    CONSTRAINT credit_payment_settings_account_name_check CHECK (
        length(btrim(account_name)) BETWEEN 1 AND 80
    ),
    CONSTRAINT credit_payment_settings_account_number_check CHECK (
        length(btrim(account_number)) BETWEEN 1 AND 40
    ),
    CONSTRAINT credit_payment_settings_qr_storage_key_check CHECK (length(qr_storage_key) > 0),
    CONSTRAINT credit_payment_settings_qr_content_type_check CHECK (
        qr_content_type IN ('image/jpeg', 'image/png')
    ),
    CONSTRAINT credit_payment_settings_admin_fk
        FOREIGN KEY (updated_by) REFERENCES users (id) ON DELETE SET NULL
);

CREATE TABLE credit_top_ups (
    id bigint GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    reference text NOT NULL,
    driver_id integer NOT NULL,
    amount bigint NOT NULL,
    payment_method text NOT NULL DEFAULT 'bank_qr',
    payer_reference text NOT NULL DEFAULT '',
    proof_storage_key text NOT NULL,
    proof_content_type text NOT NULL,
    status text NOT NULL DEFAULT 'pending',
    rejection_reason text NOT NULL DEFAULT '',
    reviewed_by integer,
    reviewed_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT credit_top_ups_reference_key UNIQUE (reference),
    CONSTRAINT credit_top_ups_reference_check CHECK (reference ~ '^TU-[2-9A-HJ-NP-Z]{8}$'),
    CONSTRAINT credit_top_ups_amount_check CHECK (amount BETWEEN 50 AND 5000),
    CONSTRAINT credit_top_ups_payment_method_check CHECK (payment_method IN ('bank_qr')),
    CONSTRAINT credit_top_ups_payer_reference_check CHECK (length(payer_reference) <= 64),
    CONSTRAINT credit_top_ups_proof_storage_key_check CHECK (length(proof_storage_key) > 0),
    CONSTRAINT credit_top_ups_proof_content_type_check CHECK (
        proof_content_type IN ('image/jpeg', 'image/png')
    ),
    CONSTRAINT credit_top_ups_status_check CHECK (status IN ('pending', 'approved', 'rejected')),
    CONSTRAINT credit_top_ups_review_check CHECK (
        (status = 'pending' AND reviewed_at IS NULL AND rejection_reason = '')
        OR (status = 'approved' AND reviewed_at IS NOT NULL AND rejection_reason = '')
        OR (
            status = 'rejected'
            AND reviewed_at IS NOT NULL
            AND length(btrim(rejection_reason)) BETWEEN 1 AND 500
        )
    ),
    CONSTRAINT credit_top_ups_driver_fk
        FOREIGN KEY (driver_id) REFERENCES users (id) ON DELETE CASCADE,
    CONSTRAINT credit_top_ups_reviewer_fk
        FOREIGN KEY (reviewed_by) REFERENCES users (id) ON DELETE SET NULL
);

CREATE INDEX credit_top_ups_driver_id_idx
    ON credit_top_ups (driver_id, id DESC);

CREATE INDEX credit_top_ups_status_id_idx
    ON credit_top_ups (status, id DESC);

CREATE INDEX credit_top_ups_proof_storage_key_idx
    ON credit_top_ups (proof_storage_key);

ALTER TABLE driver_credit_entries
    ADD COLUMN top_up_id bigint,
    ADD CONSTRAINT driver_credit_entries_top_up_fk
        FOREIGN KEY (top_up_id) REFERENCES credit_top_ups (id);

ALTER TABLE driver_credit_entries
    DROP CONSTRAINT driver_credit_entries_kind_check,
    ADD CONSTRAINT driver_credit_entries_kind_check CHECK (
        kind IN ('welcome', 'booking_fee', 'top_up')
    );

CREATE INDEX driver_credit_entries_top_up_id_idx
    ON driver_credit_entries (top_up_id)
    WHERE top_up_id IS NOT NULL;
