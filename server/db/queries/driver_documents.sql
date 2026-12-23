-- name: CreateDriverDocument :one
INSERT INTO driver_documents (
    driver_id,
    document_type,
    storage_key,
    status,
    content_type,
    size_bytes,
    checksum_sha256
)
VALUES ($1, $2, $3, $4, $5, $6, $7)
RETURNING id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at;

-- name: GetDriverDocumentByID :one
SELECT id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at
FROM driver_documents
WHERE id = $1
LIMIT 1;

-- name: ListDriverDocumentsByDriverID :many
SELECT id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at
FROM (
    SELECT DISTINCT ON (document_type)
        id, driver_id, document_type, storage_key, status, content_type,
        size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
        rejection_reason, expires_on, expiry_reminder_sent_at
    FROM driver_documents
    WHERE driver_id = $1
    ORDER BY document_type, created_at DESC, id DESC
) AS latest
ORDER BY created_at DESC, id DESC
LIMIT $2;

-- name: ListDriverDocumentsForReview :many
SELECT id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at
FROM driver_documents
WHERE status = $1
ORDER BY created_at ASC, id ASC
LIMIT $2 OFFSET $3;

-- name: ReviewDriverDocument :one
UPDATE driver_documents
SET status = $2,
    reviewed_at = $3,
    reviewed_by = $4,
    rejection_reason = sqlc.arg(rejection_reason),
    expires_on = sqlc.narg(expires_on)
WHERE id = $1
  AND status = 'pending'
RETURNING id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at;

-- name: IsDriverVerified :one
SELECT is_verified
FROM users
WHERE id = $1
  AND role = 'driver';

-- name: IsDriverDocumentLocked :one
SELECT COALESCE((
    SELECT account.is_verified
        AND document.status = 'approved'
        AND (document.expires_on IS NULL OR document.expires_on > sqlc.arg(renewable_by)::date)
    FROM driver_documents AS document
    JOIN users AS account ON account.id = document.driver_id
    WHERE document.driver_id = sqlc.arg(driver_id)
      AND document.document_type = sqlc.arg(document_type)
    ORDER BY document.created_at DESC, document.id DESC
    LIMIT 1
), false)::boolean;

-- name: DriverHasUsableDocument :one
SELECT COALESCE((
    SELECT document.status <> 'rejected'
    FROM driver_documents AS document
    WHERE document.driver_id = sqlc.arg(driver_id)
      AND document.document_type = sqlc.arg(document_type)
    ORDER BY document.created_at DESC, document.id DESC
    LIMIT 1
), false)::boolean;

-- name: MarkDriverVerifiedWhenDocumentsApproved :execrows
UPDATE users AS account
SET is_verified = true,
    updated_at = CURRENT_TIMESTAMP
WHERE account.id = sqlc.arg(driver_id)
  AND account.role = 'driver'
  AND account.account_status = 'active'
  AND account.is_verified = false
  AND (
      SELECT count(*)
      FROM (
          SELECT DISTINCT ON (document.document_type) document.status, document.expires_on
          FROM driver_documents AS document
          WHERE document.driver_id = sqlc.arg(driver_id)
            AND document.document_type = ANY(sqlc.arg(required_types)::text[])
          ORDER BY document.document_type, document.created_at DESC, document.id DESC
      ) AS latest
      WHERE latest.status = 'approved'
        AND (latest.expires_on IS NULL OR latest.expires_on >= CURRENT_DATE)
  ) = cardinality(sqlc.arg(required_types)::text[]);

-- name: LockDriverDocumentUploads :exec
SELECT pg_advisory_xact_lock(hashtext('driver-document-upload'), sqlc.arg('driver_id')::int);

-- name: DriverDocumentReusedAcrossTypes :one
SELECT EXISTS (
    SELECT 1
    FROM driver_documents
    WHERE driver_id = sqlc.arg(driver_id)
      AND document_type <> sqlc.arg(document_type)
      AND checksum_sha256 = sqlc.arg(checksum_sha256)
      AND status <> 'rejected'
);

-- name: DeletePendingDriverDocumentsOfType :many
DELETE FROM driver_documents
WHERE driver_id = $1
  AND document_type = $2
  AND status = 'pending'
RETURNING storage_key;

-- name: NotifyDriverDocumentReviewed :exec
INSERT INTO notifications (user_id, type, title, body)
VALUES ($1, 'document', $2, $3);

-- name: ReopenRejectedDriverDocument :one
UPDATE driver_documents AS document
SET status = 'pending',
    reviewed_at = NULL,
    reviewed_by = NULL,
    rejection_reason = ''
WHERE document.id = sqlc.arg(id)
  AND document.status = 'rejected'
  AND document.reviewed_by IS NOT NULL
  AND NOT EXISTS (
      SELECT 1
      FROM driver_documents AS newer
      WHERE newer.driver_id = document.driver_id
        AND newer.document_type = document.document_type
        AND (newer.created_at, newer.id) > (document.created_at, document.id)
  )
RETURNING id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at;

-- name: MarkDriverDocumentExpiryReminded :one
UPDATE driver_documents
SET expiry_reminder_sent_at = sqlc.arg(sent_at)
WHERE id = sqlc.arg(id)
  AND status = 'approved'
  AND expires_on IS NOT NULL
RETURNING id, driver_id, document_type, storage_key, status, content_type,
    size_bytes, checksum_sha256, created_at, reviewed_at, reviewed_by,
    rejection_reason, expires_on, expiry_reminder_sent_at;

-- name: MarkDueDriverDocumentExpiryReminders :many
WITH latest AS (
    SELECT DISTINCT ON (document.driver_id, document.document_type)
        document.id,
        document.status,
        document.expires_on,
        document.expiry_reminder_sent_at
    FROM driver_documents AS document
    ORDER BY document.driver_id, document.document_type, document.created_at DESC, document.id DESC
)
UPDATE driver_documents AS document
SET expiry_reminder_sent_at = sqlc.arg(sent_at)
FROM latest
WHERE document.id = latest.id
  AND latest.status = 'approved'
  AND latest.expires_on IS NOT NULL
  AND latest.expires_on <= sqlc.arg(due_by)::date
  AND (
      latest.expiry_reminder_sent_at IS NULL
      OR latest.expiry_reminder_sent_at < sqlc.arg(remind_before)::timestamptz
  )
RETURNING document.id, document.driver_id, document.document_type, document.storage_key,
    document.status, document.content_type, document.size_bytes, document.checksum_sha256,
    document.created_at, document.reviewed_at, document.reviewed_by,
    document.rejection_reason, document.expires_on, document.expiry_reminder_sent_at;
