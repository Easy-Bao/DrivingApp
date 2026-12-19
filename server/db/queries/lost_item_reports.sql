-- name: CreateLostItemReport :one
INSERT INTO lost_item_reports (ride_id, passenger_id, driver_id, description)
SELECT ride.id, ride.passenger_id, ride.driver_id, sqlc.arg('description')
FROM rides AS ride
WHERE ride.id = sqlc.arg('ride_id')
  AND ride.passenger_id = sqlc.arg('passenger_id')
  AND ride.driver_id IS NOT NULL
  AND ride.status = 'completed'
  AND ride.completed_at >= sqlc.arg('completed_after')::timestamptz
ON CONFLICT (ride_id) DO NOTHING
RETURNING id, ride_id, passenger_id, driver_id, description, status,
    driver_note, created_at, responded_at;

-- name: GetLostItemReportByRide :one
SELECT report.id, report.ride_id, report.passenger_id, report.driver_id,
    report.description, report.status, report.driver_note,
    report.created_at, report.responded_at,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    ride.completed_at
FROM lost_item_reports AS report
JOIN rides AS ride ON ride.id = report.ride_id
WHERE report.ride_id = sqlc.arg('ride_id')
  AND (report.passenger_id = sqlc.arg('user_id') OR report.driver_id = sqlc.arg('user_id'))
LIMIT 1;

-- name: ListDriverPendingLostItemReports :many
SELECT report.id, report.ride_id, report.passenger_id, report.driver_id,
    report.description, report.status, report.driver_note,
    report.created_at, report.responded_at,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    ride.completed_at
FROM lost_item_reports AS report
JOIN rides AS ride ON ride.id = report.ride_id
WHERE report.driver_id = sqlc.arg('driver_id')
  AND report.status = 'pending'
ORDER BY report.created_at DESC, report.id DESC
LIMIT 50;

-- name: RespondLostItemReport :one
UPDATE lost_item_reports
SET status = sqlc.arg('status'),
    driver_note = sqlc.arg('driver_note'),
    responded_at = CURRENT_TIMESTAMP
WHERE id = sqlc.arg('id')
  AND driver_id = sqlc.arg('driver_id')
  AND status = 'pending'
RETURNING id, ride_id, passenger_id, driver_id, description, status,
    driver_note, created_at, responded_at;

-- name: GetDriverLostItemReport :one
SELECT id, ride_id, passenger_id, driver_id, description, status,
    driver_note, created_at, responded_at
FROM lost_item_reports
WHERE id = sqlc.arg('id')
  AND driver_id = sqlc.arg('driver_id')
LIMIT 1;

-- name: NotifyLostItemReport :exec
INSERT INTO notifications (user_id, type, title, body)
VALUES ($1, 'lost_item', $2, $3);
