-- name: GetAdminDashboardCounts :one
SELECT
    (SELECT count(*) FROM users) AS users_count,
    (SELECT count(*) FROM rides) AS rides_count,
    (SELECT count(*) FROM driver_documents) AS driver_documents_count;

-- name: GetAdminAccount :one
SELECT id, COALESCE(name, '')::text AS name, email, phone, role, account_status, created_at
FROM users
WHERE id = $1;

-- name: UpdateAdminAccountName :one
UPDATE users
SET name = sqlc.arg(name),
    updated_at = CURRENT_TIMESTAMP
WHERE id = sqlc.arg(id)
  AND account_status = 'active'
RETURNING id;
