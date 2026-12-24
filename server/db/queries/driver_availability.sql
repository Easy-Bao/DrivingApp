-- name: ListOnlineDrivers :many
WITH eligible_profiles AS (
    SELECT
        profile.id,
        profile.user_id,
        profile.name,
        profile.vehicle_type,
        profile.plate_number,
        profile.rating
    FROM driver_profiles AS profile
    JOIN users AS account ON account.id = profile.user_id
    WHERE account.account_status = 'active'
      AND (
          account.is_verified = true
          OR sqlc.arg('allow_unverified_test_drivers')::boolean
      )
      AND profile.is_online = true
      AND profile.online_last_seen_at >= sqlc.arg('online_cutoff')::timestamptz
      AND EXISTS (
          SELECT 1
          FROM driver_credit_accounts AS credit
          WHERE credit.driver_id = profile.user_id
            AND credit.balance >= sqlc.arg('min_credit_balance')::bigint
      )
      AND profile.user_id = ANY(sqlc.arg('driver_ids')::int[])
      AND (
          SELECT COALESCE(SUM(active.passenger_count), 0)
          FROM rides AS active
          WHERE active.driver_id = profile.user_id
            AND active.status IN ('assigned', 'accepted', 'arrived', 'in_transit')
      ) < sqlc.arg('seat_limit')::bigint
    ORDER BY profile.id
    LIMIT sqlc.arg('limit')::int
), onboard_counts AS (
    SELECT
        ride.driver_id,
        SUM(ride.passenger_count)::bigint AS onboard_passenger_count
    FROM rides AS ride
    JOIN eligible_profiles AS profile ON profile.user_id = ride.driver_id
    WHERE ride.status IN ('assigned', 'accepted', 'arrived', 'in_transit')
    GROUP BY ride.driver_id
)
SELECT
    profile.id,
    profile.user_id,
    profile.name,
    profile.vehicle_type,
    profile.plate_number,
    profile.rating,
    COALESCE(onboard_counts.onboard_passenger_count, 0)::bigint AS onboard_passenger_count
FROM eligible_profiles AS profile
LEFT JOIN onboard_counts ON onboard_counts.driver_id = profile.user_id
ORDER BY profile.id;

-- name: ListPublicDriverSummaries :many
WITH eligible_profiles AS (
    SELECT
        profile.id,
        profile.user_id,
        profile.name,
        profile.vehicle_type,
        profile.rating
    FROM driver_profiles AS profile
    JOIN users AS account ON account.id = profile.user_id
    WHERE account.account_status = 'active'
      AND (
          account.is_verified = true
          OR sqlc.arg('allow_unverified_test_drivers')::boolean
      )
      AND profile.is_online = true
      AND profile.online_last_seen_at >= sqlc.arg('online_cutoff')::timestamptz
      AND EXISTS (
          SELECT 1
          FROM driver_credit_accounts AS credit
          WHERE credit.driver_id = profile.user_id
            AND credit.balance >= sqlc.arg('min_credit_balance')::bigint
      )
    ORDER BY profile.id
    LIMIT sqlc.arg('limit')::int
)
SELECT
    profile.user_id AS id,
    profile.name,
    profile.vehicle_type,
    profile.rating
FROM eligible_profiles AS profile
ORDER BY profile.id;

-- name: GetDriverRealtimeAccess :one
SELECT
    (
        account.account_status = 'active'
        AND (
            account.is_verified = true
            OR sqlc.arg('allow_unverified_test_drivers')::boolean
        )
    )::boolean AS allowed,
    COALESCE(
        profile.is_online = true
        AND profile.online_last_seen_at >= sqlc.arg('online_cutoff')::timestamptz,
        false
    )::boolean AS online
FROM users AS account
LEFT JOIN driver_profiles AS profile ON profile.user_id = account.id
WHERE account.id = sqlc.arg('user_id')
  AND account.role = 'driver';
