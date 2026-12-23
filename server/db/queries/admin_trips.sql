-- name: ListAdminTrips :many
SELECT
    ride.id,
    ride.booking_reference,
    ride.status,
    ride.fare_amount,
    ride.ride_type,
    ride.payment_method,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    ride.pickup_latitude,
    ride.pickup_longitude,
    ride.dropoff_latitude,
    ride.dropoff_longitude,
    ride.distance_km,
    ride.duration_minutes,
    ride.created_at,
    ride.completed_at,
    ride.passenger_id,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    COALESCE(ride.driver_id, 0)::int AS driver_id,
    COALESCE(NULLIF(ride.driver_name, ''), driver.name, '')::text AS driver_name,
    COALESCE(driver.phone, '')::text AS driver_phone,
    COALESCE(ride.vehicle_type, '')::text AS vehicle_type,
    COALESCE(ride.plate_number, '')::text AS plate_number,
    ride.cancellation_reason,
    ride.cancellation_responsibility,
    ride.cancellation_details,
    (CASE
        WHEN ride.cancelled_by IS NULL THEN ''
        WHEN ride.cancelled_by = ride.passenger_id THEN 'passenger'
        WHEN ride.cancelled_by = ride.driver_id THEN 'driver'
        ELSE 'admin'
    END)::text AS cancelled_by_role
FROM rides AS ride
JOIN users AS passenger ON passenger.id = ride.passenger_id
LEFT JOIN users AS driver ON driver.id = ride.driver_id
WHERE (sqlc.narg(ride_id)::int IS NULL OR ride.id = sqlc.narg(ride_id)::int)
  AND (
      sqlc.arg(view)::text = 'all'
      OR (
          sqlc.arg(view)::text = 'active'
          AND ride.status IN ('requested', 'assigned', 'accepted', 'arrived', 'in_transit')
      )
      OR (sqlc.arg(view)::text = 'cancelled' AND ride.status = 'cancelled')
      OR (
          sqlc.arg(view)::text = 'pending_review'
          AND ride.status = 'cancelled'
          AND ride.cancellation_responsibility = 'pending_review'
      )
  )
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (ride.created_at, ride.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR ride.booking_reference ILIKE sqlc.arg(search)::text
      OR COALESCE(passenger.name, '') ILIKE sqlc.arg(search)::text
      OR passenger.phone ILIKE sqlc.arg(search)::text
      OR COALESCE(NULLIF(ride.driver_name, ''), driver.name, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(driver.phone, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(ride.plate_number, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(ride.pickup_name, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(ride.dropoff_name, '') ILIKE sqlc.arg(search)::text
      OR ride.id = sqlc.arg(search_id)::bigint
  )
ORDER BY ride.created_at DESC, ride.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ListAdminTripEvents :many
SELECT
    event.id,
    event.event_type,
    event.from_status,
    event.to_status,
    event.reason,
    event.responsibility,
    event.details,
    event.created_at,
    COALESCE(actor.name, '')::text AS actor_name,
    actor.role AS actor_role
FROM ride_events AS event
JOIN users AS actor ON actor.id = event.actor_id
WHERE event.ride_id = sqlc.arg(ride_id)
ORDER BY event.created_at, event.id;

-- name: ListAdminBidSessions :many
SELECT
    session.id,
    session.booking_reference,
    session.status,
    session.ride_type,
    session.pickup_name,
    session.dropoff_name,
    COALESCE(session.passenger_note, '')::text AS passenger_note,
    session.distance_km,
    session.duration_minutes,
    session.offered_fare,
    COALESCE(session.fare_discount, '')::text AS fare_discount,
    session.expires_at,
    session.created_at,
    session.passenger_id,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    COALESCE(session.target_driver_id, 0)::int AS target_driver_id,
    COALESCE(target.name, '')::text AS target_driver_name,
    COALESCE(session.accepted_driver_id, 0)::int AS accepted_driver_id
FROM bid_sessions AS session
JOIN users AS passenger ON passenger.id = session.passenger_id
LEFT JOIN users AS target ON target.id = session.target_driver_id
WHERE (
      sqlc.arg(view)::text = 'all'
      OR (
          sqlc.arg(view)::text = 'open'
          AND session.status = 'open'
          AND session.expires_at > sqlc.arg(now)::timestamptz
      )
  )
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (session.created_at, session.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR session.booking_reference ILIKE sqlc.arg(search)::text
      OR COALESCE(passenger.name, '') ILIKE sqlc.arg(search)::text
      OR passenger.phone ILIKE sqlc.arg(search)::text
      OR session.pickup_name ILIKE sqlc.arg(search)::text
      OR session.dropoff_name ILIKE sqlc.arg(search)::text
      OR session.id = sqlc.arg(search_id)::bigint
  )
ORDER BY session.created_at DESC, session.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ListAdminBidOffers :many
SELECT
    offer.id,
    offer.session_id,
    offer.driver_id,
    COALESCE(NULLIF(offer.driver_name, ''), driver.name, '')::text AS driver_name,
    COALESCE(offer.plate_number, '')::text AS plate_number,
    COALESCE(offer.vehicle_type, '')::text AS vehicle_type,
    offer.proposed_fare,
    offer.status,
    offer.created_at
FROM bid_offers AS offer
JOIN users AS driver ON driver.id = offer.driver_id
WHERE offer.session_id = ANY(sqlc.arg(session_ids)::int[])
ORDER BY offer.session_id, offer.created_at, offer.id;
