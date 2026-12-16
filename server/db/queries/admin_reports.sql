-- name: ReportTripsByDay :many
SELECT
    (ride.created_at AT TIME ZONE sqlc.arg(tz)::text)::date AS day,
    count(*)::bigint AS requested,
    count(*) FILTER (WHERE ride.status = 'completed')::bigint AS completed,
    count(*) FILTER (WHERE ride.status = 'cancelled')::bigint AS cancelled,
    COALESCE(sum(ride.distance_km) FILTER (WHERE ride.status = 'completed'), 0)::float8 AS distance_km,
    COALESCE(sum(ride.fare_amount) FILTER (WHERE ride.status = 'completed'), 0)::bigint AS completed_fares
FROM rides AS ride
WHERE ride.created_at >= sqlc.arg(range_start)::timestamptz
  AND ride.created_at < sqlc.arg(range_end)::timestamptz
GROUP BY 1
ORDER BY 1 DESC;

-- name: ReportRevenueByDay :many
SELECT
    (ride.completed_at AT TIME ZONE sqlc.arg(tz)::text)::date AS day,
    count(*)::bigint AS completed,
    count(*) FILTER (WHERE settlement.cash_outcome = 'paid')::bigint AS paid,
    COALESCE(sum(settlement.gross_fare) FILTER (WHERE settlement.cash_outcome = 'paid'), 0)::bigint AS gross_paid,
    COALESCE(sum(settlement.commission_amount) FILTER (WHERE settlement.cash_outcome = 'paid'), 0)::bigint AS commission,
    COALESCE(sum(settlement.driver_payout_amount) FILTER (WHERE settlement.cash_outcome = 'paid'), 0)::bigint AS driver_payout,
    COALESCE(sum(settlement.gross_fare) FILTER (WHERE settlement.cash_outcome <> 'paid'), 0)::bigint AS unconfirmed
FROM rides AS ride
JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
WHERE ride.status = 'completed'
  AND ride.completed_at >= sqlc.arg(range_start)::timestamptz
  AND ride.completed_at < sqlc.arg(range_end)::timestamptz
GROUP BY 1
ORDER BY 1 DESC;

-- name: ReportDriverPerformance :many
WITH ride_totals AS (
    SELECT
        ride.driver_id,
        count(*) FILTER (WHERE ride.status = 'completed') AS completed,
        count(*) FILTER (
            WHERE ride.status = 'cancelled'
              AND (
                  ride.cancellation_responsibility = 'driver_fault'
                  OR (
                      ride.cancelled_by = ride.driver_id
                      AND ride.cancellation_responsibility NOT IN (
                          'passenger_fault',
                          'safety_related',
                          'no_fault',
                          'system_fault'
                      )
                  )
              )
        ) AS driver_cancelled,
        sum(ride.fare_amount) FILTER (WHERE ride.status = 'completed') AS completed_fares
    FROM rides AS ride
    WHERE ride.driver_id IS NOT NULL
      AND ride.created_at >= sqlc.arg(range_start)::timestamptz
      AND ride.created_at < sqlc.arg(range_end)::timestamptz
    GROUP BY ride.driver_id
),
offer_totals AS (
    SELECT
        offer.driver_id,
        count(*) AS offers,
        count(*) FILTER (WHERE offer.status = 'accepted') AS offers_won
    FROM bid_offers AS offer
    WHERE offer.created_at >= sqlc.arg(range_start)::timestamptz
      AND offer.created_at < sqlc.arg(range_end)::timestamptz
    GROUP BY offer.driver_id
),
rating_totals AS (
    SELECT review.driver_id, avg(review.rating) AS rating, count(*) AS ratings
    FROM reviews AS review
    WHERE review.created_at >= sqlc.arg(range_start)::timestamptz
      AND review.created_at < sqlc.arg(range_end)::timestamptz
    GROUP BY review.driver_id
)
SELECT
    driver.id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS name,
    COALESCE(profile.plate_number, '')::text AS plate_number,
    COALESCE(ride_totals.completed, 0)::bigint AS completed,
    COALESCE(ride_totals.driver_cancelled, 0)::bigint AS driver_cancelled,
    COALESCE(ride_totals.completed_fares, 0)::bigint AS completed_fares,
    COALESCE(offer_totals.offers, 0)::bigint AS offers,
    COALESCE(offer_totals.offers_won, 0)::bigint AS offers_won,
    COALESCE(rating_totals.rating, 0)::float8 AS rating,
    COALESCE(rating_totals.ratings, 0)::bigint AS ratings
FROM users AS driver
LEFT JOIN driver_profiles AS profile ON profile.user_id = driver.id
LEFT JOIN ride_totals ON ride_totals.driver_id = driver.id
LEFT JOIN offer_totals ON offer_totals.driver_id = driver.id
LEFT JOIN rating_totals ON rating_totals.driver_id = driver.id
WHERE driver.role = 'driver'
  AND (ride_totals.driver_id IS NOT NULL OR offer_totals.driver_id IS NOT NULL)
ORDER BY completed DESC, completed_fares DESC, driver.id
LIMIT sqlc.arg(row_limit)::int;

-- name: ReportRiderCohorts :many
WITH activity AS (
    SELECT
        ride.passenger_id,
        count(*) FILTER (WHERE ride.status = 'completed') AS completed,
        count(*) FILTER (WHERE ride.status = 'cancelled') AS cancelled,
        sum(ride.fare_amount) FILTER (WHERE ride.status = 'completed') AS spend
    FROM rides AS ride
    WHERE ride.created_at >= sqlc.arg(range_start)::timestamptz
      AND ride.created_at < sqlc.arg(range_end)::timestamptz
    GROUP BY ride.passenger_id
)
SELECT
    date_trunc('month', rider.created_at AT TIME ZONE sqlc.arg(tz)::text)::date AS cohort,
    count(*)::bigint AS riders,
    count(activity.passenger_id) FILTER (WHERE activity.completed > 0)::bigint AS active_riders,
    COALESCE(sum(activity.completed), 0)::bigint AS completed,
    COALESCE(sum(activity.cancelled), 0)::bigint AS cancelled,
    COALESCE(sum(activity.spend), 0)::bigint AS spend
FROM users AS rider
LEFT JOIN activity ON activity.passenger_id = rider.id
WHERE rider.role = 'passenger'
  AND rider.account_status <> 'deleted'
GROUP BY 1
ORDER BY 1 DESC
LIMIT 12;

-- name: ReportCancellations :many
SELECT
    COALESCE(NULLIF(ride.cancellation_reason, ''), 'unspecified')::text AS reason,
    (CASE
        WHEN ride.cancelled_by IS NULL THEN 'system'
        WHEN ride.cancelled_by = ride.passenger_id THEN 'rider'
        WHEN ride.cancelled_by = ride.driver_id THEN 'driver'
        ELSE 'admin'
    END)::text AS cancelled_by,
    COALESCE(NULLIF(ride.cancellation_responsibility, ''), 'pending_review')::text AS responsibility,
    count(*)::bigint AS cancellations,
    COALESCE(sum(ride.fare_amount), 0)::bigint AS lost_fares
FROM rides AS ride
WHERE ride.status = 'cancelled'
  AND ride.created_at >= sqlc.arg(range_start)::timestamptz
  AND ride.created_at < sqlc.arg(range_end)::timestamptz
GROUP BY 1, 2, 3
ORDER BY cancellations DESC, reason;

-- name: ReportPeakHours :many
SELECT
    extract(hour FROM ride.created_at AT TIME ZONE sqlc.arg(tz)::text)::int AS hour,
    count(*)::bigint AS requested,
    count(*) FILTER (WHERE ride.status = 'completed')::bigint AS completed,
    count(*) FILTER (WHERE ride.status = 'cancelled')::bigint AS cancelled,
    COALESCE(avg(ride.fare_amount) FILTER (WHERE ride.status = 'completed'), 0)::float8 AS average_fare
FROM rides AS ride
WHERE ride.created_at >= sqlc.arg(range_start)::timestamptz
  AND ride.created_at < sqlc.arg(range_end)::timestamptz
GROUP BY 1
ORDER BY 1;

-- name: ReportDocumentExpiry :many
SELECT
    date_trunc('month', document.expires_on)::date AS month,
    document.document_type,
    count(*)::bigint AS documents
FROM driver_documents AS document
JOIN users AS driver ON driver.id = document.driver_id
WHERE document.status = 'approved'
  AND document.expires_on IS NOT NULL
  AND document.expires_on < sqlc.arg(until)::date
  AND driver.account_status <> 'deleted'
  AND NOT EXISTS (
      SELECT 1
      FROM driver_documents AS newer
      WHERE newer.driver_id = document.driver_id
        AND newer.document_type = document.document_type
        AND (newer.created_at, newer.id) > (document.created_at, document.id)
  )
GROUP BY 1, 2
ORDER BY 1, 2;
