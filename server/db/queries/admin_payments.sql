-- name: ListAdminDriverEarnings :many
SELECT
    driver.id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS name,
    driver.phone,
    COALESCE(profile.plate_number, '')::text AS plate_number,
    driver.account_status,
    COALESCE(totals.completed_trips, 0)::bigint AS completed_trips,
    COALESCE(totals.fares_amount, 0)::bigint AS fares_amount,
    totals.last_trip_at::timestamptz AS last_trip_at
FROM users AS driver
LEFT JOIN driver_profiles AS profile ON profile.user_id = driver.id
LEFT JOIN LATERAL (
    SELECT
        count(*) AS completed_trips,
        sum(ride.fare_amount) AS fares_amount,
        max(ride.completed_at) AS last_trip_at
    FROM rides AS ride
    WHERE ride.driver_id = driver.id
      AND ride.status = 'completed'
) AS totals ON true
WHERE driver.role = 'driver'
  AND driver.account_status <> 'deleted'
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (COALESCE(totals.last_trip_at, to_timestamp(1)), driver.id)
          < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(NULLIF(profile.name, ''), driver.name, '') ILIKE sqlc.arg(search)::text
      OR driver.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(profile.plate_number, '') ILIKE sqlc.arg(search)::text
      OR driver.id = sqlc.arg(search_id)::bigint
  )
ORDER BY COALESCE(totals.last_trip_at, to_timestamp(1)) DESC, driver.id DESC
LIMIT sqlc.arg(row_limit)::int;
