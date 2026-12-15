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
ORDER BY
    (report.status IN ('submitted', 'under_review')) DESC,
    CASE report.severity WHEN 'critical' THEN 0 WHEN 'high' THEN 1 ELSE 2 END,
    report.created_at DESC,
    report.id DESC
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
ORDER BY (review.event_id IS NULL) DESC, event.created_at DESC, event.id DESC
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
