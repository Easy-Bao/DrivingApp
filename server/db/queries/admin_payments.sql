-- name: ListAdminSettlements :many
SELECT
    settlement.id,
    settlement.ride_id,
    ride.booking_reference,
    ride.status AS ride_status,
    settlement.gross_fare,
    COALESCE(settlement.commission_bps, 0)::int AS commission_bps,
    settlement.commission_amount,
    settlement.driver_payout_amount,
    settlement.payment_status,
    settlement.cash_outcome,
    settlement.cash_received_amount,
    settlement.cash_change_amount,
    settlement.settled_at,
    settlement.created_at,
    ride.completed_at,
    COALESCE(ride.driver_id, 0)::int AS driver_id,
    COALESCE(NULLIF(ride.driver_name, ''), driver.name, '')::text AS driver_name,
    COALESCE(driver.phone, '')::text AS driver_phone,
    COALESCE(ride.plate_number, '')::text AS plate_number,
    COALESCE(passenger.name, '')::text AS passenger_name,
    passenger.phone AS passenger_phone,
    COALESCE(ride.pickup_name, '')::text AS pickup_name,
    COALESCE(ride.dropoff_name, '')::text AS dropoff_name,
    COALESCE(review.resolution, '')::text AS resolution,
    COALESCE(review.note, '')::text AS resolution_note,
    review.reviewed_at,
    COALESCE(reviewer.name, '')::text AS reviewer_name
FROM ride_settlements AS settlement
JOIN rides AS ride ON ride.id = settlement.ride_id
JOIN users AS passenger ON passenger.id = ride.passenger_id
LEFT JOIN users AS driver ON driver.id = ride.driver_id
LEFT JOIN ride_settlement_reviews AS review ON review.settlement_id = settlement.id
LEFT JOIN users AS reviewer ON reviewer.id = review.reviewed_by
WHERE (sqlc.narg(settlement_id)::int IS NULL OR settlement.id = sqlc.narg(settlement_id)::int)
  AND (
      sqlc.arg(view)::text = 'all'
      OR (
          sqlc.arg(view)::text = 'attention'
          AND ride.status = 'completed'
          AND settlement.cash_outcome <> 'paid'
          AND review.settlement_id IS NULL
      )
  )
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (settlement.created_at, settlement.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR ride.booking_reference ILIKE sqlc.arg(search)::text
      OR COALESCE(NULLIF(ride.driver_name, ''), driver.name, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(driver.phone, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(ride.plate_number, '') ILIKE sqlc.arg(search)::text
      OR COALESCE(passenger.name, '') ILIKE sqlc.arg(search)::text
      OR passenger.phone ILIKE sqlc.arg(search)::text
      OR settlement.id = sqlc.arg(search_id)::bigint
  )
ORDER BY settlement.created_at DESC, settlement.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ResolveSettlement :one
INSERT INTO ride_settlement_reviews (settlement_id, resolution, note, reviewed_by, reviewed_at)
SELECT settlement.id, sqlc.arg(resolution), sqlc.arg(note), sqlc.narg(reviewed_by), sqlc.arg(reviewed_at)
FROM ride_settlements AS settlement
JOIN rides AS ride ON ride.id = settlement.ride_id
WHERE settlement.id = sqlc.arg(settlement_id)
  AND ride.status = 'completed'
  AND settlement.cash_outcome <> 'paid'
ON CONFLICT (settlement_id) DO UPDATE
SET resolution = EXCLUDED.resolution,
    note = EXCLUDED.note,
    reviewed_by = EXCLUDED.reviewed_by,
    reviewed_at = EXCLUDED.reviewed_at
RETURNING settlement_id;

-- name: SettlementExists :one
SELECT EXISTS (SELECT 1 FROM ride_settlements WHERE id = sqlc.arg(settlement_id))::boolean;

-- name: ListAdminWalletLedger :many
SELECT
    ledger.id,
    ledger.driver_id,
    COALESCE(driver.name, '')::text AS driver_name,
    ledger.ride_id,
    ride.booking_reference,
    ledger.amount,
    ledger.commission_amount,
    ledger.kind,
    ledger.created_at
FROM wallet_ledgers AS ledger
JOIN users AS driver ON driver.id = ledger.driver_id
JOIN rides AS ride ON ride.id = ledger.ride_id
WHERE (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (ledger.created_at, ledger.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(driver.name, '') ILIKE sqlc.arg(search)::text
      OR ride.booking_reference ILIKE sqlc.arg(search)::text
      OR ledger.kind ILIKE sqlc.arg(search)::text
      OR ledger.id = sqlc.arg(search_id)::bigint
      OR ledger.driver_id = sqlc.arg(search_id)::bigint
  )
ORDER BY ledger.created_at DESC, ledger.id DESC
LIMIT sqlc.arg(row_limit)::int;

-- name: ListAdminDriverEarnings :many
SELECT
    driver.id,
    COALESCE(NULLIF(profile.name, ''), driver.name, '')::text AS name,
    driver.phone,
    COALESCE(profile.plate_number, '')::text AS plate_number,
    driver.account_status,
    COALESCE(wallet.balance, 0)::bigint AS balance,
    wallet.updated_at AS balance_updated_at,
    COALESCE(totals.completed_trips, 0)::bigint AS completed_trips,
    COALESCE(totals.paid_trips, 0)::bigint AS paid_trips,
    COALESCE(totals.gross_paid, 0)::bigint AS gross_paid,
    COALESCE(totals.commission_paid, 0)::bigint AS commission_paid,
    COALESCE(totals.payout_paid, 0)::bigint AS payout_paid,
    COALESCE(totals.unconfirmed_trips, 0)::bigint AS unconfirmed_trips,
    COALESCE(totals.unconfirmed_amount, 0)::bigint AS unconfirmed_amount,
    totals.last_trip_at::timestamptz AS last_trip_at
FROM users AS driver
LEFT JOIN driver_profiles AS profile ON profile.user_id = driver.id
LEFT JOIN driver_wallet_accounts AS wallet ON wallet.driver_id = driver.id
LEFT JOIN LATERAL (
    SELECT
        count(*) AS completed_trips,
        count(*) FILTER (WHERE settlement.cash_outcome = 'paid') AS paid_trips,
        sum(settlement.gross_fare) FILTER (WHERE settlement.cash_outcome = 'paid') AS gross_paid,
        sum(settlement.commission_amount) FILTER (WHERE settlement.cash_outcome = 'paid') AS commission_paid,
        sum(settlement.driver_payout_amount) FILTER (WHERE settlement.cash_outcome = 'paid') AS payout_paid,
        count(*) FILTER (WHERE settlement.cash_outcome <> 'paid') AS unconfirmed_trips,
        sum(settlement.gross_fare) FILTER (WHERE settlement.cash_outcome <> 'paid') AS unconfirmed_amount,
        max(ride.completed_at) AS last_trip_at
    FROM rides AS ride
    JOIN ride_settlements AS settlement ON settlement.ride_id = ride.id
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
