-- name: ListDriverRides :many
WITH ride_page AS (
    SELECT candidate.id, candidate.created_at
    FROM rides AS candidate
    WHERE candidate.driver_id = sqlc.arg('driver_id')
      AND (
          (sqlc.arg('active_only')::boolean = true AND candidate.status IN ('assigned', 'accepted', 'arrived', 'in_transit'))
          OR
          (sqlc.arg('active_only')::boolean = false AND candidate.status IN ('completed', 'cancelled'))
      )
      AND (sqlc.narg('status')::text IS NULL OR candidate.status = sqlc.narg('status')::text)
      AND (sqlc.narg('created_from')::timestamptz IS NULL OR candidate.created_at >= sqlc.narg('created_from')::timestamptz)
      AND (sqlc.narg('created_before')::timestamptz IS NULL OR candidate.created_at < sqlc.narg('created_before')::timestamptz)
      AND (sqlc.narg('search_pattern')::text IS NULL
           OR candidate.booking_reference ILIKE sqlc.narg('search_pattern')::text
           OR COALESCE(candidate.pickup_name, '') ILIKE sqlc.narg('search_pattern')::text
           OR COALESCE(candidate.dropoff_name, '') ILIKE sqlc.narg('search_pattern')::text)
      AND (sqlc.narg('before_created_at')::timestamptz IS NULL
           OR (candidate.created_at, candidate.id) < (sqlc.narg('before_created_at')::timestamptz, sqlc.arg('before_id')::int))
    ORDER BY candidate.created_at DESC, candidate.id DESC
    LIMIT sqlc.arg('limit')::int
    OFFSET sqlc.arg('offset')::int
)
SELECT sqlc.embed(ride),
    COALESCE(settlement.payment_status, 'unpaid') AS payment_status,
    COALESCE(settlement.cash_received_amount, 0)::bigint AS cash_received_amount,
    COALESCE(settlement.cash_change_amount, 0)::bigint AS cash_change_amount,
    COALESCE(settlement.cash_outcome, 'unpaid') AS cash_outcome,
    CAST((settlement.settled_at IS NOT NULL) AS boolean) AS cash_settled,
    settlement.commission_bps,
    COALESCE(settlement.commission_amount, 0)::bigint AS commission_amount,
    COALESCE(settlement.driver_payout_amount, 0)::bigint AS driver_payout_amount,
    COALESCE(NULLIF(passenger_profile.name, ''), user_account.name, '') AS passenger_name,
    CASE
        WHEN ride.status IN ('assigned', 'accepted', 'arrived', 'in_transit')
             OR (
                 ride.status = 'completed'
                 AND ride.completed_at IS NOT NULL
                 AND ride.completed_at + interval '24 hours' > CURRENT_TIMESTAMP
             )
        THEN COALESCE(user_account.phone, '')
        ELSE ''
    END::text AS passenger_phone,
    passenger_review.rating AS passenger_rating,
    passenger_review.comment AS passenger_feedback
FROM ride_page
JOIN rides AS ride ON ride.id = ride_page.id
LEFT JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
LEFT JOIN users AS user_account ON user_account.id = ride.passenger_id
LEFT JOIN passenger_profiles AS passenger_profile ON passenger_profile.user_id = ride.passenger_id
LEFT JOIN reviews AS passenger_review ON passenger_review.ride_id = ride.id
ORDER BY ride_page.created_at DESC, ride_page.id DESC;

-- name: ListPassengerRides :many
SELECT sqlc.embed(ride),
    COALESCE(settlement.payment_status, 'unpaid') AS payment_status,
    COALESCE(settlement.cash_received_amount, 0)::bigint AS cash_received_amount,
    COALESCE(settlement.cash_change_amount, 0)::bigint AS cash_change_amount,
    COALESCE(settlement.cash_outcome, 'unpaid') AS cash_outcome,
    CAST((settlement.settled_at IS NOT NULL) AS boolean) AS cash_settled,
    settlement.commission_bps,
    COALESCE(settlement.commission_amount, 0)::bigint AS commission_amount,
    COALESCE(settlement.driver_payout_amount, 0)::bigint AS driver_payout_amount,
    COALESCE(driver_profile.name, '') AS driver_profile_name,
    COALESCE(driver_profile.vehicle_type, '') AS driver_profile_vehicle_type,
    COALESCE(driver_profile.plate_number, '') AS driver_profile_plate_number
FROM rides AS ride
LEFT JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
LEFT JOIN driver_profiles AS driver_profile ON driver_profile.user_id = ride.driver_id
WHERE ride.passenger_id = sqlc.arg('passenger_id')
AND (sqlc.narg('before_created_at')::timestamptz IS NULL
       OR (ride.created_at, ride.id) < (sqlc.narg('before_created_at')::timestamptz, sqlc.arg('before_id')::int))
AND (sqlc.narg('status')::text IS NULL OR ride.status = sqlc.narg('status')::text)
AND (sqlc.narg('created_from')::timestamptz IS NULL OR ride.created_at >= sqlc.narg('created_from')::timestamptz)
AND (sqlc.narg('created_before')::timestamptz IS NULL OR ride.created_at < sqlc.narg('created_before')::timestamptz)
AND (sqlc.narg('search_pattern')::text IS NULL
     OR ride.booking_reference ILIKE sqlc.narg('search_pattern')::text
     OR COALESCE(ride.pickup_name, '') ILIKE sqlc.narg('search_pattern')::text
     OR COALESCE(ride.dropoff_name, '') ILIKE sqlc.narg('search_pattern')::text)
ORDER BY ride.created_at DESC, ride.id DESC
LIMIT sqlc.arg('limit')::int
OFFSET sqlc.arg('offset')::int;

-- name: ListRecentPassengerRides :many
SELECT sqlc.embed(ride),
    COALESCE(settlement.payment_status, 'unpaid') AS payment_status,
    COALESCE(settlement.cash_received_amount, 0)::bigint AS cash_received_amount,
    COALESCE(settlement.cash_change_amount, 0)::bigint AS cash_change_amount,
    COALESCE(settlement.cash_outcome, 'unpaid') AS cash_outcome,
    CAST((settlement.settled_at IS NOT NULL) AS boolean) AS cash_settled,
    settlement.commission_bps,
    COALESCE(settlement.commission_amount, 0)::bigint AS commission_amount,
    COALESCE(settlement.driver_payout_amount, 0)::bigint AS driver_payout_amount,
    COALESCE(driver_profile.name, '') AS driver_profile_name,
    COALESCE(driver_profile.vehicle_type, '') AS driver_profile_vehicle_type,
    COALESCE(driver_profile.plate_number, '') AS driver_profile_plate_number
FROM rides AS ride
LEFT JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
LEFT JOIN driver_profiles AS driver_profile ON driver_profile.user_id = ride.driver_id
WHERE ride.passenger_id = sqlc.arg('passenger_id')
  AND ride.status = 'completed'
ORDER BY ride.id DESC
LIMIT sqlc.arg('limit')::int;
