-- name: ReviewCancelledRide :one
UPDATE rides
SET cancellation_responsibility = sqlc.arg(responsibility)
WHERE id = sqlc.arg(ride_id)
  AND status = 'cancelled'
RETURNING id;

-- name: RideExists :one
SELECT EXISTS (SELECT 1 FROM rides WHERE id = sqlc.arg(ride_id))::boolean;

-- name: ListAdminCancellationReviews :many
SELECT DISTINCT ON (event.ride_id)
    event.ride_id,
    event.responsibility,
    event.details AS note,
    event.created_at,
    COALESCE(actor.name, '')::text AS reviewer_name
FROM ride_events AS event
JOIN users AS actor ON actor.id = event.actor_id
WHERE event.event_type = 'ride.cancellation_reviewed'
  AND event.ride_id = ANY(sqlc.arg(ride_ids)::int[])
ORDER BY event.ride_id, event.created_at DESC, event.id DESC;

-- name: ListAdminSafetyReports :many
SELECT
    report.id,
    report.ride_id,
    ride.booking_reference,
    report.reporter_role,
    report.category,
    report.severity,
    report.description,
    report.status,
    report.created_at,
    report.reporter_id,
    COALESCE(reporter.name, '')::text AS reporter_name,
    reporter.phone AS reporter_phone,
    report.reported_user_id,
    COALESCE(reported.name, '')::text AS reported_name,
    reported.phone AS reported_phone,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    COALESCE(review.note, '')::text AS review_note,
    review.reviewed_at,
    COALESCE(reviewer.name, '')::text AS reviewer_name
FROM ride_reports AS report
JOIN rides AS ride ON ride.id = report.ride_id
JOIN users AS reporter ON reporter.id = report.reporter_id
JOIN users AS reported ON reported.id = report.reported_user_id
LEFT JOIN ride_report_reviews AS review ON review.report_id = report.id
LEFT JOIN users AS reviewer ON reviewer.id = review.reviewed_by
CROSS JOIN LATERAL (
    SELECT (
        (report.status IN ('submitted', 'under_review'))::int * 3
        + CASE report.severity WHEN 'critical' THEN 2 WHEN 'high' THEN 1 ELSE 0 END
    ) AS list_rank
) AS priority
WHERE (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (priority.list_rank, report.created_at, report.id)
          < (sqlc.arg(cursor_rank)::int, sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR ride.booking_reference ILIKE sqlc.arg(search)::text
      OR replace(report.category, '_', ' ') ILIKE sqlc.arg(search)::text
      OR report.description ILIKE sqlc.arg(search)::text
      OR COALESCE(reporter.name, '') ILIKE sqlc.arg(search)::text
      OR reporter.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(reported.name, '') ILIKE sqlc.arg(search)::text
      OR reported.phone ILIKE sqlc.arg(search)::text
      OR report.id = sqlc.arg(search_id)::bigint
      OR report.ride_id = sqlc.arg(search_id)::bigint
  )
ORDER BY priority.list_rank DESC, report.created_at DESC, report.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: UpdateRideReportStatus :one
UPDATE ride_reports
SET status = sqlc.arg(status)
WHERE id = sqlc.arg(id)
RETURNING id;

-- name: RecordRideReportReview :exec
INSERT INTO ride_report_reviews (report_id, note, reviewed_by, reviewed_at)
VALUES (sqlc.arg(report_id), sqlc.arg(note), sqlc.narg(reviewed_by), sqlc.arg(reviewed_at))
ON CONFLICT (report_id) DO UPDATE
SET note = EXCLUDED.note,
    reviewed_by = EXCLUDED.reviewed_by,
    reviewed_at = EXCLUDED.reviewed_at;

-- name: ListAdminEmergencyStops :many
SELECT
    event.id,
    event.ride_id,
    ride.booking_reference,
    event.reason,
    event.details,
    event.from_status,
    event.created_at,
    COALESCE(actor.name, '')::text AS actor_name,
    actor.role AS actor_role,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    COALESCE(NULLIF(ride.driver_name, ''), driver.name, '')::text AS driver_name,
    COALESCE(driver.phone, '')::text AS driver_phone,
    COALESCE(ride.plate_number, '')::text AS plate_number,
    COALESCE(ride.vehicle_type, '')::text AS vehicle_type,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    ride.pickup_latitude,
    ride.pickup_longitude,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    ride.dropoff_latitude,
    ride.dropoff_longitude,
    COALESCE(review.summary, '')::text AS resolution_summary,
    review.resolved_at,
    COALESCE(resolver.name, '')::text AS resolver_name
FROM ride_events AS event
JOIN rides AS ride ON ride.id = event.ride_id
JOIN users AS actor ON actor.id = event.actor_id
JOIN users AS passenger ON passenger.id = ride.passenger_id
LEFT JOIN users AS driver ON driver.id = ride.driver_id
LEFT JOIN ride_emergency_reviews AS review ON review.event_id = event.id
LEFT JOIN users AS resolver ON resolver.id = review.resolved_by
WHERE event.event_type = 'ride.emergency_stopped'
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR ((review.event_id IS NULL)::int, event.created_at, event.id)
          < (sqlc.arg(cursor_rank)::int, sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR ride.booking_reference ILIKE sqlc.arg(search)::text
      OR COALESCE(passenger.name, '') ILIKE sqlc.arg(search)::text
      OR passenger.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(NULLIF(ride.driver_name, ''), driver.name, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(driver.phone, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(ride.plate_number, '') ILIKE sqlc.arg(search)::text
      OR event.id = sqlc.arg(search_id)::bigint
      OR event.ride_id = sqlc.arg(search_id)::bigint
  )
ORDER BY (review.event_id IS NULL)::int DESC, event.created_at DESC, event.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ResolveEmergencyStop :one
INSERT INTO ride_emergency_reviews (event_id, summary, resolved_by, resolved_at)
SELECT event.id, sqlc.arg(summary), sqlc.narg(resolved_by), sqlc.arg(resolved_at)
FROM ride_events AS event
WHERE event.id = sqlc.arg(event_id)
  AND event.event_type = 'ride.emergency_stopped'
ON CONFLICT (event_id) DO NOTHING
RETURNING event_id;

-- name: EmergencyStopExists :one
SELECT EXISTS (
    SELECT 1
    FROM ride_events
    WHERE id = sqlc.arg(event_id)
      AND event_type = 'ride.emergency_stopped'
)::boolean;
