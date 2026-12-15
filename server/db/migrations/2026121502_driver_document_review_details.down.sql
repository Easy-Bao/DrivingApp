DROP INDEX IF EXISTS driver_document_approved_expiry;

ALTER TABLE driver_documents
    DROP CONSTRAINT IF EXISTS driver_documents_rejection_reason_check,
    DROP COLUMN IF EXISTS expiry_reminder_sent_at,
    DROP COLUMN IF EXISTS expires_on,
    DROP COLUMN IF EXISTS rejection_reason;
