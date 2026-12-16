-- name: EnsureDriverCreditAccount :exec
INSERT INTO driver_credit_accounts (driver_id)
VALUES ($1)
ON CONFLICT (driver_id) DO NOTHING;

-- name: LockDriverCreditBalance :one
SELECT balance
FROM driver_credit_accounts
WHERE driver_id = $1
FOR UPDATE;

-- name: GetDriverCreditBalance :one
SELECT COALESCE((
    SELECT balance FROM driver_credit_accounts WHERE driver_id = $1
), 0)::bigint AS balance;

-- name: SetDriverCreditBalance :exec
UPDATE driver_credit_accounts
SET balance = sqlc.arg('balance'),
    updated_at = CURRENT_TIMESTAMP
WHERE driver_id = sqlc.arg('driver_id');

-- name: GetDriverCreditEntryByKey :one
SELECT id, driver_id, kind, amount, balance_after, ride_id, top_up_id, idempotency_key, created_at
FROM driver_credit_entries
WHERE idempotency_key = $1;

-- name: CreateDriverCreditEntry :one
INSERT INTO driver_credit_entries (
    driver_id, kind, amount, balance_after, ride_id, top_up_id, idempotency_key
)
VALUES ($1, $2, $3, $4, $5, $6, $7)
RETURNING id, driver_id, kind, amount, balance_after, ride_id, top_up_id, idempotency_key, created_at;

-- name: ListDriverCreditEntries :many
SELECT entry.id, entry.driver_id, entry.kind, entry.amount, entry.balance_after,
    entry.ride_id, entry.top_up_id, entry.idempotency_key, entry.created_at,
    COALESCE(ride.booking_reference, '')::text AS booking_reference,
    COALESCE(top_up.reference, '')::text AS top_up_reference
FROM driver_credit_entries AS entry
LEFT JOIN rides AS ride ON ride.id = entry.ride_id
LEFT JOIN credit_top_ups AS top_up ON top_up.id = entry.top_up_id
WHERE entry.driver_id = sqlc.arg('driver_id')
  AND (sqlc.narg('before_id')::bigint IS NULL OR entry.id < sqlc.narg('before_id')::bigint)
ORDER BY entry.id DESC
LIMIT sqlc.arg('row_limit')::int;
