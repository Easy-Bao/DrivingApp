-- name: LockRequestedRideForAcceptance :one
SELECT id, passenger_id, driver_id, status, fare_amount, ride_type,
    pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name,
    distance_km, duration_minutes, driver_name, vehicle_type, plate_number,
    driver_rating, created_at, completed_at, arrived_at, waiting_until,
    cancelled_by, cancellation_reason, cancellation_responsibility,
    cancellation_details, bid_session_id, payment_method, passenger_count
FROM rides
WHERE id = $1
  AND status = 'requested'
LIMIT 1
FOR UPDATE;

-- name: CountDriverSeatsTaken :one
SELECT COALESCE(SUM(passenger_count), 0)::bigint
FROM rides
WHERE driver_id = $1
  AND status IN ('assigned', 'accepted', 'arrived', 'in_transit');

-- name: LockPendingBidOfferForAcceptance :one
SELECT id, session_id, driver_id, driver_name, plate_number, vehicle_type,
    proposed_fare, status, created_at
FROM bid_offers
WHERE id = $1
  AND session_id = $2
  AND status = 'pending'
LIMIT 1
FOR UPDATE;

-- name: GetBidOfferDriverForAcceptance :one
SELECT driver_id
FROM bid_offers
WHERE id = $1
  AND session_id = $2
  AND status = 'pending'
LIMIT 1;

-- name: MarkBidOfferAccepted :one
UPDATE bid_offers
SET status = 'accepted'
WHERE id = $1
  AND status = 'pending'
RETURNING id, session_id, driver_id, driver_name, plate_number, vehicle_type,
    proposed_fare, status, created_at;

-- name: RejectCompetingBidOffers :many
-- One ordered statement locks the session's competing offers and the driver's
-- offers to groups that no longer fit, so two acceptances that touch each
-- other's sessions take row locks in the same order instead of deadlocking.
WITH targets AS (
    SELECT candidate.id
    FROM bid_offers AS candidate
    WHERE candidate.status = 'pending'
      AND candidate.id <> sqlc.arg('accepted_offer_id')
      AND (
          candidate.session_id = sqlc.arg('session_id')
          OR (
              candidate.driver_id = sqlc.arg('driver_id')
              AND EXISTS (
                  SELECT 1
                  FROM bid_sessions AS other
                  WHERE other.id = candidate.session_id
                    AND other.passenger_count > sqlc.arg('free_seats')::int
              )
          )
      )
    ORDER BY candidate.id
    FOR UPDATE
),
rejected AS (
    UPDATE bid_offers
    SET status = 'rejected'
    FROM targets
    WHERE bid_offers.id = targets.id
    RETURNING bid_offers.id, bid_offers.session_id, bid_offers.driver_id,
        bid_offers.driver_name, bid_offers.plate_number,
        bid_offers.vehicle_type, bid_offers.proposed_fare,
        bid_offers.status, bid_offers.created_at
)
SELECT rejected.id AS offer_id,
    rejected.session_id AS offer_session_id,
    rejected.driver_id AS offer_driver_id,
    rejected.driver_name AS offer_driver_name,
    rejected.plate_number AS offer_plate_number,
    rejected.vehicle_type AS offer_vehicle_type,
    rejected.proposed_fare AS offer_proposed_fare,
    rejected.status AS offer_status,
    rejected.created_at AS offer_created_at,
    sqlc.embed(bid_sessions)
FROM rejected
JOIN bid_sessions ON bid_sessions.id = rejected.session_id
ORDER BY rejected.id;

-- name: RejectDriverPendingBidOffers :many
WITH targets AS (
    SELECT candidate.id
    FROM bid_offers AS candidate
    WHERE candidate.driver_id = sqlc.arg('driver_id')
      AND candidate.status = 'pending'
      AND EXISTS (
          SELECT 1
          FROM bid_sessions AS other
          WHERE other.id = candidate.session_id
            AND other.passenger_count > sqlc.arg('free_seats')::int
      )
    ORDER BY candidate.id
    FOR UPDATE
),
rejected AS (
    UPDATE bid_offers
    SET status = 'rejected'
    FROM targets
    WHERE bid_offers.id = targets.id
    RETURNING bid_offers.id, bid_offers.session_id, bid_offers.driver_id,
        bid_offers.driver_name, bid_offers.plate_number,
        bid_offers.vehicle_type, bid_offers.proposed_fare,
        bid_offers.status, bid_offers.created_at
)
SELECT rejected.id AS offer_id,
    rejected.session_id AS offer_session_id,
    rejected.driver_id AS offer_driver_id,
    rejected.driver_name AS offer_driver_name,
    rejected.plate_number AS offer_plate_number,
    rejected.vehicle_type AS offer_vehicle_type,
    rejected.proposed_fare AS offer_proposed_fare,
    rejected.status AS offer_status,
    rejected.created_at AS offer_created_at,
    sqlc.embed(bid_sessions)
FROM rejected
JOIN bid_sessions ON bid_sessions.id = rejected.session_id
ORDER BY rejected.id;

-- name: MarkBidSessionAccepted :one
UPDATE bid_sessions
SET status = 'accepted',
    accepted_driver_id = $2
WHERE id = $1
  AND status = 'open'
RETURNING id, booking_reference, passenger_id, ride_type, pickup_latitude, pickup_longitude,
    pickup_name, dropoff_latitude, dropoff_longitude, dropoff_name,
    passenger_note, distance_km, duration_minutes, offered_fare,
    status, target_driver_id, accepted_driver_id, expires_at, created_at, fare_discount, payment_method,
    passenger_count;

-- name: CreateAcceptedRide :one
INSERT INTO rides (
    passenger_id, driver_id, status, fare_amount,
    pickup_latitude, pickup_longitude, pickup_name,
    dropoff_latitude, dropoff_longitude, dropoff_name,
    distance_km, duration_minutes, driver_name, vehicle_type, plate_number,
    driver_rating, bid_session_id, booking_reference, payment_method, accepted_at,
    passenger_count
)
VALUES (
    $1, $2, 'accepted', $3, $4, $5, $6, $7, $8, $9, $10, $11,
    $12, $13, $14, $15, $16,
    COALESCE((SELECT booking_reference FROM bid_sessions WHERE id = $16), allocate_booking_reference()),
    COALESCE((SELECT payment_method FROM bid_sessions WHERE id = $16), 'cash'),
    CURRENT_TIMESTAMP,
    COALESCE((SELECT passenger_count FROM bid_sessions WHERE id = $16), 1)
)
RETURNING *;

-- name: GetRideByBidSessionID :one
SELECT sqlc.embed(ride),
    COALESCE(settlement.payment_status, 'unpaid') AS payment_status,
    COALESCE(settlement.cash_received_amount, 0)::bigint AS cash_received_amount,
    COALESCE(settlement.cash_change_amount, 0)::bigint AS cash_change_amount,
    COALESCE(settlement.cash_outcome, 'unpaid') AS cash_outcome,
    settlement.commission_bps,
    COALESCE(settlement.commission_amount, 0)::bigint AS commission_amount,
    COALESCE(settlement.driver_payout_amount, 0)::bigint AS driver_payout_amount
FROM rides AS ride
LEFT JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
WHERE ride.bid_session_id = $1
LIMIT 1;

-- name: AcceptRideFromRequest :one
UPDATE rides
SET status = 'accepted',
    driver_id = $2,
    driver_name = $3,
    vehicle_type = $4,
    plate_number = $5,
    driver_rating = $6,
    accepted_at = CURRENT_TIMESTAMP
WHERE id = $1
  AND status = 'requested'
RETURNING *;

-- name: CreateRideSettlement :one
INSERT INTO ride_settlements (
    ride_id, gross_fare, commission_bps, commission_amount,
    driver_payout_amount, payment_status
)
VALUES ($1, $2, $3, $4, $5, 'unpaid')
RETURNING id, ride_id, gross_fare, commission_bps, commission_amount,
    driver_payout_amount, payment_status, cash_received_at,
    cash_received_amount, cash_change_amount, cash_outcome, settled_at,
    created_at, updated_at;
