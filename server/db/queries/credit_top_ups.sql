-- name: GetCreditPaymentSettings :one
SELECT settings.bank_name, settings.account_name, settings.account_number,
    settings.qr_storage_key, settings.qr_content_type, settings.updated_at,
    COALESCE(editor.name, '')::text AS updated_by_name
FROM credit_payment_settings AS settings
LEFT JOIN users AS editor ON editor.id = settings.updated_by
WHERE settings.id = 1;

-- name: LockCreditPaymentSettingsQRCode :one
SELECT qr_storage_key, qr_content_type
FROM credit_payment_settings
WHERE id = 1
FOR UPDATE;

-- name: SaveCreditPaymentSettings :one
INSERT INTO credit_payment_settings (
    id, bank_name, account_name, account_number, qr_storage_key, qr_content_type,
    updated_by, updated_at
)
VALUES (
    1, sqlc.arg('bank_name'), sqlc.arg('account_name'), sqlc.arg('account_number'),
    sqlc.arg('qr_storage_key'), sqlc.arg('qr_content_type'), sqlc.narg('updated_by'),
    sqlc.arg('updated_at')
)
ON CONFLICT (id) DO UPDATE
SET bank_name = EXCLUDED.bank_name,
    account_name = EXCLUDED.account_name,
    account_number = EXCLUDED.account_number,
    qr_storage_key = EXCLUDED.qr_storage_key,
    qr_content_type = EXCLUDED.qr_content_type,
    updated_by = EXCLUDED.updated_by,
    updated_at = EXCLUDED.updated_at
RETURNING updated_at;

-- name: CountPendingCreditTopUps :one
SELECT count(*)::int
FROM credit_top_ups
WHERE driver_id = $1
  AND status = 'pending';

-- name: CreateCreditTopUp :one
INSERT INTO credit_top_ups (
    reference, driver_id, amount, payment_method, payer_reference,
    proof_storage_key, proof_content_type, price_amount, commission_amount
)
VALUES ($1, $2, $3, $4, $5, $6, $7, $8, $9)
RETURNING id, reference, driver_id, amount, payment_method, payer_reference,
    proof_storage_key, proof_content_type, status, rejection_reason,
    reviewed_by, reviewed_at, created_at, price_amount, commission_amount;

-- name: ListDriverCreditTopUps :many
SELECT id, reference, driver_id, amount, payment_method, payer_reference,
    proof_storage_key, proof_content_type, status, rejection_reason,
    reviewed_by, reviewed_at, created_at, price_amount, commission_amount
FROM credit_top_ups
WHERE driver_id = sqlc.arg('driver_id')
  AND (sqlc.narg('before_id')::bigint IS NULL OR id < sqlc.narg('before_id')::bigint)
ORDER BY id DESC
LIMIT sqlc.arg('row_limit')::int;

-- name: ListAdminCreditTopUps :many
SELECT top_up.id, top_up.reference, top_up.driver_id, top_up.amount,
    top_up.payment_method, top_up.payer_reference, top_up.proof_storage_key,
    top_up.proof_content_type,
    top_up.status, top_up.rejection_reason, top_up.reviewed_at, top_up.created_at,
    top_up.price_amount, top_up.commission_amount,
    COALESCE(driver.name, '')::text AS driver_name,
    COALESCE(driver.phone, '')::text AS driver_phone,
    COALESCE(reviewer.name, '')::text AS reviewer_name,
    COALESCE(account.balance, 0)::bigint AS driver_balance
FROM credit_top_ups AS top_up
JOIN users AS driver ON driver.id = top_up.driver_id
LEFT JOIN users AS reviewer ON reviewer.id = top_up.reviewed_by
LEFT JOIN driver_credit_accounts AS account ON account.driver_id = top_up.driver_id
WHERE (sqlc.narg('top_up_id')::bigint IS NULL OR top_up.id = sqlc.narg('top_up_id')::bigint)
  AND (sqlc.arg('status')::text = 'all' OR top_up.status = sqlc.arg('status')::text)
  AND (sqlc.narg('before_id')::bigint IS NULL OR top_up.id < sqlc.narg('before_id')::bigint)
  AND (
      sqlc.arg('search')::text = ''
      OR top_up.reference ILIKE sqlc.arg('search')::text
      OR top_up.payer_reference ILIKE sqlc.arg('search')::text
      OR COALESCE(driver.name, '') ILIKE sqlc.arg('search')::text
      OR COALESCE(driver.phone, '') ILIKE sqlc.arg('search')::text
  )
ORDER BY top_up.id DESC
LIMIT sqlc.arg('row_limit')::int;

-- name: LockCreditTopUp :one
SELECT id, reference, driver_id, amount, payment_method, payer_reference,
    proof_storage_key, proof_content_type, status, rejection_reason,
    reviewed_by, reviewed_at, created_at, price_amount, commission_amount
FROM credit_top_ups
WHERE id = $1
FOR UPDATE;

-- name: ReviewCreditTopUp :exec
UPDATE credit_top_ups
SET status = sqlc.arg('status'),
    rejection_reason = sqlc.arg('rejection_reason'),
    reviewed_by = sqlc.narg('reviewed_by'),
    reviewed_at = sqlc.arg('reviewed_at')
WHERE id = sqlc.arg('id')
  AND status = 'pending';

-- name: NotifyDriverCreditTopUpReviewed :exec
INSERT INTO notifications (user_id, type, title, body)
VALUES ($1, 'credit_top_up', $2, $3);
