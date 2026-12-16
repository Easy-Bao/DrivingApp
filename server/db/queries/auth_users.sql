-- name: CreateUser :one
INSERT INTO users (name, phone, email, password_hash, role, is_verified)
VALUES ($1, $2, $3, $4, $5, $6)
RETURNING id, name, phone, email, password_hash, role, is_verified,
    account_status, created_at, updated_at;

-- name: DeleteUnverifiedDriver :execrows
DELETE FROM users
WHERE id = $1
  AND role = 'driver'
  AND is_verified = false
  AND account_status = 'active';

-- name: MarkUserVerified :execrows
UPDATE users
SET is_verified = true,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1
  AND is_verified = false;

-- name: UpdateUserPassword :execrows
UPDATE users
SET password_hash = $2,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1;

-- name: UpgradeUserPasswordHash :execrows
UPDATE users
SET password_hash = sqlc.arg(password_hash),
    updated_at = CURRENT_TIMESTAMP
WHERE id = sqlc.arg(id)
  AND password_hash = sqlc.arg(expected_hash);

-- name: CreateDriverProfile :exec
INSERT INTO driver_profiles (user_id, name, vehicle_type, plate_number)
VALUES ($1, $2, $3, $4);

-- name: CreatePassengerProfile :exec
INSERT INTO passenger_profiles (user_id, name)
VALUES ($1, $2);

-- name: GetDriverProfileByUserID :one
SELECT name, vehicle_type, plate_number
FROM driver_profiles
WHERE user_id = $1
LIMIT 1;

-- name: GetPassengerProfileByUserID :one
SELECT name, preferred_ride_type
FROM passenger_profiles
WHERE user_id = $1
LIMIT 1;

-- name: LockAdminSetup :exec
SELECT pg_advisory_xact_lock(7311001);

-- name: AccountContactsTaken :one
SELECT
    EXISTS (SELECT 1 FROM users WHERE email = sqlc.arg(email)::text) AS email_taken,
    EXISTS (SELECT 1 FROM users WHERE phone = sqlc.arg(phone)::text) AS phone_taken;

-- name: AdminAccountExists :one
SELECT EXISTS (SELECT 1 FROM users WHERE role = 'admin');

-- name: CreateAdminAccount :one
INSERT INTO users (name, phone, email, password_hash, role, is_verified, account_status)
VALUES (sqlc.arg(name), sqlc.arg(phone), sqlc.arg(email), sqlc.arg(password_hash), 'admin', true, 'active')
ON CONFLICT DO NOTHING
RETURNING id;

-- name: PhoneTakenByAnotherUser :one
SELECT EXISTS (
    SELECT 1
    FROM users
    WHERE phone = sqlc.arg(phone)::text
      AND id <> sqlc.arg(exclude_user_id)::int
);

-- name: DriverHasUploadedDocuments :one
SELECT EXISTS (
    SELECT 1
    FROM driver_documents
    WHERE driver_id = sqlc.arg(driver_id)::int
);
