-- name: ListAdminLostItemReports :many
SELECT
    report.id,
    report.ride_id,
    COALESCE(ride.booking_reference, '')::text AS booking_reference,
    report.description,
    report.status,
    report.driver_note,
    report.created_at,
    report.responded_at,
    report.passenger_id,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    report.driver_id,
    COALESCE(driver.name, '')::text AS driver_name,
    driver.phone AS driver_phone,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name
FROM lost_item_reports AS report
JOIN rides AS ride ON ride.id = report.ride_id
JOIN users AS passenger ON passenger.id = report.passenger_id
JOIN users AS driver ON driver.id = report.driver_id
WHERE (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR ((report.status = 'pending')::int, report.created_at, report.id)
          < (sqlc.arg(cursor_rank)::int, sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(ride.booking_reference, '') ILIKE sqlc.arg(search)::text
      OR report.description ILIKE sqlc.arg(search)::text
      OR COALESCE(passenger.name, '') ILIKE sqlc.arg(search)::text
      OR passenger.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(driver.name, '') ILIKE sqlc.arg(search)::text
      OR driver.phone ILIKE sqlc.arg(search)::text
      OR report.ride_id = sqlc.arg(search_id)::bigint
  )
ORDER BY (report.status = 'pending')::int DESC, report.created_at DESC, report.id DESC
LIMIT sqlc.arg(row_limit)::int;
