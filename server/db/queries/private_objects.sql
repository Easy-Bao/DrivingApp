-- name: CreateExternalPrivateObject :exec
INSERT INTO private_objects (
    storage_key,
    external_storage_key,
    content_type,
    size_bytes,
    checksum_sha256
)
VALUES ($1, $2, $3, $4, $5);

-- name: GetPrivateObjectByStorageKey :one
SELECT storage_key, COALESCE(external_storage_key, '')::text AS external_storage_key,
    content_type, size_bytes, checksum_sha256
FROM private_objects
WHERE storage_key = $1
LIMIT 1;

-- name: GetNextPrivateObjectForExternalStorageMigration :one
SELECT id, storage_key, content_type, size_bytes, checksum_sha256
FROM private_objects
WHERE external_storage_key IS NULL
ORDER BY id
LIMIT 1;

-- name: SetPrivateObjectExternalStorageKey :execrows
UPDATE private_objects
SET external_storage_key = sqlc.arg('external_storage_key'),
    external_verified_at = now()
WHERE id = sqlc.arg('id')
  AND external_storage_key IS NULL
  AND size_bytes = sqlc.arg('size_bytes')
  AND checksum_sha256 = sqlc.arg('checksum_sha256');

-- name: CountPrivateObjectsPendingExternalStorage :one
SELECT count(*)::bigint
FROM private_objects
WHERE external_storage_key IS NULL OR external_verified_at IS NULL;

-- name: GetNextExternalPrivateObjectForVerification :one
SELECT id, storage_key, external_storage_key, content_type, size_bytes,
    checksum_sha256
FROM private_objects
WHERE id > sqlc.arg('after_id')
  AND external_storage_key IS NOT NULL
ORDER BY id
LIMIT 1;

-- name: SetPrivateObjectExternalStorageVerifiedAt :execrows
UPDATE private_objects
SET external_verified_at = now()
WHERE id = sqlc.arg('id')
  AND external_storage_key = sqlc.arg('external_storage_key')
  AND size_bytes = sqlc.arg('size_bytes')
  AND checksum_sha256 = sqlc.arg('checksum_sha256');

-- name: DeletePrivateObjectByStorageKey :exec
DELETE FROM private_objects
WHERE storage_key = $1;

-- name: ListOrphanedPrivateObjects :many
SELECT po.id
FROM private_objects AS po
WHERE po.id > sqlc.arg('after_id')
  AND po.created_at < sqlc.arg('created_before')
  AND NOT EXISTS (
      SELECT 1 FROM passenger_profiles AS profile
      WHERE profile.avatar_storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM driver_documents AS document
      WHERE document.storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM chat_messages AS message
      WHERE message.image_key = po.storage_key
        AND message.image_key <> ''
  )
  AND NOT EXISTS (
      SELECT 1 FROM credit_top_ups AS top_up
      WHERE top_up.proof_storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM credit_payment_settings AS settings
      WHERE settings.qr_storage_key = po.storage_key
  )
ORDER BY po.id
LIMIT sqlc.arg('batch_size');

-- name: DeleteOrphanedPrivateObject :one
DELETE FROM private_objects AS po
WHERE po.id = sqlc.arg('id')
  AND po.created_at < sqlc.arg('created_before')
  AND NOT EXISTS (
      SELECT 1 FROM passenger_profiles AS profile
      WHERE profile.avatar_storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM driver_documents AS document
      WHERE document.storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM chat_messages AS message
      WHERE message.image_key = po.storage_key
        AND message.image_key <> ''
  )
  AND NOT EXISTS (
      SELECT 1 FROM credit_top_ups AS top_up
      WHERE top_up.proof_storage_key = po.storage_key
  )
  AND NOT EXISTS (
      SELECT 1 FROM credit_payment_settings AS settings
      WHERE settings.qr_storage_key = po.storage_key
  )
RETURNING po.external_storage_key;
