-- name: GetDriverOnlinePresence :one
SELECT dp.is_online, dp.online_last_seen_at
FROM driver_profiles AS dp
INNER JOIN users AS u ON u.id = dp.user_id
WHERE dp.user_id = $1
  AND u.account_status = 'active'
LIMIT 1;

-- name: GetDriverProfileByUserIDFull :one
SELECT id, user_id, name, vehicle_type, plate_number, rating, is_online,
    online_last_seen_at, created_at, updated_at
FROM driver_profiles
WHERE user_id = $1
LIMIT 1;

-- name: LockDriverProfileByUserID :one
SELECT id, user_id, name, vehicle_type, plate_number, rating, is_online,
    online_last_seen_at, created_at, updated_at
FROM driver_profiles
WHERE user_id = $1
LIMIT 1
FOR UPDATE;

-- name: LockDriverProfileForOnlineStatus :one
SELECT id, user_id, name, vehicle_type, plate_number, rating, is_online,
    online_last_seen_at, created_at, updated_at
FROM driver_profiles
WHERE user_id = sqlc.arg('user_id')
  AND (
      user_id = sqlc.arg('target_id')
      OR id = sqlc.arg('target_id')
  )
LIMIT 1
FOR UPDATE;

-- name: GetPassengerProfileByUserIDFull :one
SELECT id, user_id, name, address, gender, avatar_storage_key,
    avatar_content_type, preferred_ride_type, created_at, updated_at
FROM passenger_profiles
WHERE user_id = $1
LIMIT 1;

-- name: LockPassengerProfileByUserID :one
SELECT id, user_id, name, address, gender, avatar_storage_key,
    avatar_content_type, preferred_ride_type, created_at, updated_at
FROM passenger_profiles
WHERE user_id = $1
LIMIT 1
FOR UPDATE;

-- name: LockUserByID :one
SELECT id, name, phone, email, password_hash, role, is_verified,
    account_status, created_at, updated_at
FROM users
WHERE id = $1
LIMIT 1
FOR UPDATE;

-- name: UpdateUserProfile :one
UPDATE users
SET name = $2,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1
RETURNING id, name, phone, email, password_hash, role, is_verified,
    account_status, created_at, updated_at;

-- name: UpdateDriverProfile :one
UPDATE driver_profiles
SET name = $3,
    vehicle_type = $4,
    plate_number = $5,
    updated_at = CURRENT_TIMESTAMP
WHERE driver_profiles.id = $1
  AND driver_profiles.user_id = $2
RETURNING driver_profiles.id, driver_profiles.user_id, driver_profiles.name,
    driver_profiles.vehicle_type, driver_profiles.plate_number,
    driver_profiles.rating, driver_profiles.is_online,
    driver_profiles.online_last_seen_at, driver_profiles.created_at,
    driver_profiles.updated_at;

-- name: UpdateDriverOnlineStatus :one
UPDATE driver_profiles
SET is_online = sqlc.arg('is_online'),
    online_last_seen_at = CASE
        WHEN sqlc.arg('is_online')::boolean THEN CURRENT_TIMESTAMP
        ELSE NULL
    END,
    updated_at = CURRENT_TIMESTAMP
FROM users AS account
WHERE driver_profiles.user_id = sqlc.arg('user_id')
  AND (
      driver_profiles.user_id = sqlc.arg('target_id')
      OR driver_profiles.id = sqlc.arg('target_id')
  )
  AND account.id = driver_profiles.user_id
  AND (
      sqlc.arg('is_online')::boolean = false
      OR (
          account.account_status = 'active'
          AND (
              account.is_verified = true
              OR sqlc.arg('allow_unverified_test_drivers')::boolean
          )
      )
  )
RETURNING driver_profiles.id, driver_profiles.user_id, driver_profiles.name,
    driver_profiles.vehicle_type, driver_profiles.plate_number,
    driver_profiles.rating, driver_profiles.is_online,
    driver_profiles.online_last_seen_at, driver_profiles.created_at,
    driver_profiles.updated_at;

-- name: SetDriverOfflineByUserID :exec
UPDATE driver_profiles
SET is_online = false,
    online_last_seen_at = NULL,
    updated_at = CURRENT_TIMESTAMP
WHERE user_id = $1
  AND is_online = true;

-- name: UpdatePassengerProfile :one
UPDATE passenger_profiles
SET name = $3,
    address = $4,
    gender = $5,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1
  AND user_id = $2
RETURNING id, user_id, name, address, gender, avatar_storage_key,
    avatar_content_type, preferred_ride_type, created_at, updated_at;

-- name: UpdatePassengerAvatar :execrows
UPDATE passenger_profiles
SET avatar_storage_key = $3,
    avatar_content_type = $4,
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1
  AND user_id = $2;

-- name: ListNotifications :many
SELECT id, user_id, type, title, body, is_read, created_at
FROM notifications
WHERE user_id = $1
ORDER BY id DESC
LIMIT $2 OFFSET $3;

-- name: DeleteNotification :execrows
DELETE FROM notifications
WHERE id = $1 AND user_id = $2;

-- name: MarkNotificationRead :execrows
UPDATE notifications
SET is_read = true
WHERE id = $1 AND user_id = $2;

-- name: CountUnreadNotifications :one
SELECT count(*)::int AS unread
FROM notifications
WHERE user_id = $1 AND is_read = false;

-- name: MarkAllNotificationsRead :exec
UPDATE notifications
SET is_read = true
WHERE user_id = $1 AND is_read = false;

-- name: TouchDriverOnlineLastSeen :execrows
UPDATE driver_profiles
SET online_last_seen_at = CURRENT_TIMESTAMP
WHERE user_id = sqlc.arg('user_id')
  AND is_online = true;

-- name: RequireDriverVehicleReview :exec
WITH unverified AS (
    UPDATE users
    SET is_verified = false,
        updated_at = CURRENT_TIMESTAMP
    WHERE id = sqlc.arg(driver_id)
      AND role = 'driver'
)
UPDATE driver_documents
SET status = 'rejected',
    reviewed_at = CURRENT_TIMESTAMP,
    reviewed_by = NULL,
    rejection_reason = 'Vehicle details changed.'
WHERE driver_id = sqlc.arg(driver_id)
  AND document_type IN ('vehicle_registration', 'vehicle_photo')
  AND status IN ('pending', 'approved');
