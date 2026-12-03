-- name: UserHasOpenCommitments :one
SELECT (
    EXISTS (
        SELECT 1 FROM rides ride
        WHERE (ride.passenger_id = sqlc.arg('user_id')::int OR ride.driver_id = sqlc.arg('user_id')::int)
          AND ride.status IN ('requested', 'assigned', 'accepted', 'arrived', 'in_transit')
    )
    OR EXISTS (
        SELECT 1 FROM bid_sessions open_session
        WHERE open_session.passenger_id = sqlc.arg('user_id')::int AND open_session.status = 'open'
    )
    OR EXISTS (
        SELECT 1 FROM bid_offers offer
        JOIN bid_sessions session ON session.id = offer.session_id
        WHERE offer.driver_id = sqlc.arg('user_id')::int
          AND offer.status = 'pending'
          AND session.status = 'open'
    )
)::boolean AS busy;

-- name: DriverWalletBalance :one
SELECT COALESCE((
    SELECT balance FROM driver_wallet_accounts WHERE driver_id = $1
), 0)::bigint AS balance;

-- name: PassengerAvatarStorageKey :one
SELECT COALESCE((
    SELECT avatar_storage_key FROM passenger_profiles WHERE user_id = $1
), '')::text AS storage_key;

-- name: AnonymizeUser :execrows
UPDATE users
SET name = '',
    email = 'deleted-' || id || '@deleted.invalid',
    phone = 'deleted-' || id,
    password_hash = '!deleted',
    is_verified = false,
    account_status = 'deleted',
    updated_at = CURRENT_TIMESTAMP
WHERE id = $1
  AND account_status = 'active';

-- name: AnonymizePassengerProfile :exec
UPDATE passenger_profiles
SET name = '',
    address = NULL,
    gender = 'Prefer not to say',
    avatar_storage_key = NULL,
    avatar_content_type = NULL,
    preferred_ride_type = NULL,
    updated_at = CURRENT_TIMESTAMP
WHERE user_id = $1;

-- name: AnonymizeDriverProfile :exec
UPDATE driver_profiles
SET name = '',
    plate_number = '',
    is_online = false,
    online_last_seen_at = NULL,
    updated_at = CURRENT_TIMESTAMP
WHERE user_id = $1;

-- name: ClearReviewerName :exec
UPDATE reviews SET passenger_name = NULL WHERE passenger_id = $1;

-- name: DeleteUserNotifications :exec
DELETE FROM notifications WHERE user_id = $1;
