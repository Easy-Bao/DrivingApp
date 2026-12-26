-- name: ListAdminDrivers :many
SELECT
    driver.id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS name,
    driver.email,
    driver.phone,
    driver.is_verified,
    driver.account_status,
    COALESCE(suspension.reason, '')::text AS suspension_reason,
    suspension.suspended_at,
    driver.created_at,
    COALESCE(profile.vehicle_type, '')::text AS vehicle_type,
    COALESCE(profile.plate_number, '')::text AS plate_number,
    COALESCE(profile.rating, 0)::double precision AS rating,
    (
        COALESCE(profile.is_online, false)
        AND profile.online_last_seen_at >= sqlc.arg(online_since)::timestamptz
    )::boolean AS online,
    COALESCE(credit.balance, 0)::bigint AS credit_balance,
    (
        SELECT count(*)
        FROM rides AS ride
        WHERE ride.driver_id = driver.id
          AND ride.status = 'completed'
    )::bigint AS completed_trips,
    (
        SELECT count(*)
        FROM reviews AS review
        WHERE review.driver_id = driver.id
    )::bigint AS rating_count
FROM users AS driver
LEFT JOIN driver_profiles AS profile ON profile.user_id = driver.id
LEFT JOIN driver_credit_accounts AS credit ON credit.driver_id = driver.id
LEFT JOIN user_suspensions AS suspension ON suspension.user_id = driver.id
WHERE driver.role = 'driver'
  AND driver.account_status <> 'deleted'
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (driver.created_at, driver.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(NULLIF(profile.name, ''), driver.name, '') ILIKE sqlc.arg(search)::text
      OR driver.email ILIKE sqlc.arg(search)::text
      OR driver.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(profile.plate_number, '') ILIKE sqlc.arg(search)::text
      OR driver.id = sqlc.arg(search_id)::bigint
  )
ORDER BY driver.created_at DESC, driver.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ListAdminRiders :many
SELECT
    rider.id,
    COALESCE(NULLIF(profile.name, ''), rider.name, '')::text AS name,
    rider.email,
    rider.phone,
    rider.account_status,
    COALESCE(suspension.reason, '')::text AS suspension_reason,
    suspension.suspended_at,
    rider.created_at,
    COALESCE(trips.completed_trips, 0)::bigint AS completed_trips,
    COALESCE(trips.cancelled_trips, 0)::bigint AS cancelled_trips,
    COALESCE(trips.spend_amount, 0)::bigint AS spend_amount,
    COALESCE(ratings.average_rating, 0)::double precision AS rating,
    COALESCE(ratings.rating_count, 0)::bigint AS rating_count
FROM users AS rider
LEFT JOIN passenger_profiles AS profile ON profile.user_id = rider.id
LEFT JOIN user_suspensions AS suspension ON suspension.user_id = rider.id
LEFT JOIN LATERAL (
    SELECT
        count(*) FILTER (WHERE ride.status = 'completed') AS completed_trips,
        count(*) FILTER (WHERE ride.status = 'cancelled' AND ride.cancelled_by = rider.id) AS cancelled_trips,
        sum(ride.fare_amount) FILTER (WHERE ride.status = 'completed') AS spend_amount
    FROM rides AS ride
    WHERE ride.passenger_id = rider.id
) AS trips ON true
LEFT JOIN LATERAL (
    SELECT avg(review.rating) AS average_rating, count(*) AS rating_count
    FROM passenger_reviews AS review
    WHERE review.passenger_id = rider.id
) AS ratings ON true
WHERE rider.role = 'passenger'
  AND rider.account_status <> 'deleted'
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (rider.created_at, rider.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(NULLIF(profile.name, ''), rider.name, '') ILIKE sqlc.arg(search)::text
      OR rider.email ILIKE sqlc.arg(search)::text
      OR rider.phone ILIKE sqlc.arg(search)::text
      OR rider.id = sqlc.arg(search_id)::bigint
  )
ORDER BY rider.created_at DESC, rider.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: SuspendManagedUser :one
UPDATE users
SET account_status = 'suspended',
    updated_at = CURRENT_TIMESTAMP
WHERE id = sqlc.arg(id)
  AND role = sqlc.arg(role)
  AND account_status = 'active'
RETURNING id;

-- name: RecordUserSuspension :exec
INSERT INTO user_suspensions (user_id, reason, suspended_at, suspended_by)
VALUES (sqlc.arg(user_id), sqlc.arg(reason), sqlc.arg(suspended_at), sqlc.narg(suspended_by))
ON CONFLICT (user_id) DO UPDATE
SET reason = EXCLUDED.reason,
    suspended_at = EXCLUDED.suspended_at,
    suspended_by = EXCLUDED.suspended_by;

-- name: ReactivateManagedUser :one
UPDATE users
SET account_status = 'active',
    updated_at = CURRENT_TIMESTAMP
WHERE id = sqlc.arg(id)
  AND role = sqlc.arg(role)
  AND account_status = 'suspended'
RETURNING id;

-- name: ClearUserSuspension :exec
DELETE FROM user_suspensions
WHERE user_id = sqlc.arg(user_id);

-- name: TakeSuspendedDriverOffline :exec
UPDATE driver_profiles
SET is_online = false,
    updated_at = CURRENT_TIMESTAMP
WHERE user_id = sqlc.arg(driver_id);

-- name: GetManagedUserState :one
SELECT account_status
FROM users
WHERE id = sqlc.arg(id)
  AND role = sqlc.arg(role);

-- name: ListAdminOperators :many
SELECT
    operator.id,
    COALESCE(operator.name, '')::text AS name,
    operator.email,
    operator.phone,
    operator.account_status,
    COALESCE(suspension.reason, '')::text AS suspension_reason,
    suspension.suspended_at,
    operator.created_at,
    activity.last_active_at::timestamptz AS last_active_at,
    COALESCE(actions.action_count, 0)::bigint AS action_count
FROM users AS operator
LEFT JOIN user_suspensions AS suspension ON suspension.user_id = operator.id
LEFT JOIN LATERAL (
    SELECT max(COALESCE(session.last_used_at, session.created_at)) AS last_active_at
    FROM refresh_sessions AS session
    WHERE session.user_id = operator.id
) AS activity ON true
LEFT JOIN LATERAL (
    SELECT count(*) AS action_count
    FROM audit_events AS event
    WHERE event.actor_id = operator.id
) AS actions ON true
WHERE operator.role = 'admin'
  AND operator.account_status <> 'deleted'
ORDER BY operator.created_at, operator.id
LIMIT sqlc.arg(row_limit)::int;
