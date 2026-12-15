ALTER TABLE driver_documents
    ADD COLUMN rejection_reason text NOT NULL DEFAULT '',
    ADD COLUMN expires_on date,
    ADD COLUMN expiry_reminder_sent_at timestamptz,
    ADD CONSTRAINT driver_documents_rejection_reason_check
        CHECK (char_length(rejection_reason) <= 500);

CREATE INDEX driver_document_approved_expiry
    ON driver_documents (expires_on, driver_id)
    WHERE status = 'approved' AND expires_on IS NOT NULL;
