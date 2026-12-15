-- name: GetAdminOverviewTotals :one
SELECT
    count(*)::bigint AS trips,
    count(*) FILTER (WHERE r.status = 'completed')::bigint AS completed,
    count(*) FILTER (WHERE r.status = 'cancelled')::bigint AS cancelled,
    count(*) FILTER (WHERE r.status = 'requested')::bigint AS dispatching,
    count(*) FILTER (
        WHERE r.status IN ('assigned', 'accepted', 'arrived', 'in_transit')
    )::bigint AS in_progress,
    COALESCE(sum(r.fare_amount) FILTER (WHERE r.status = 'completed'), 0)::bigint AS revenue_amount,
    count(DISTINCT r.driver_id) FILTER (WHERE r.driver_id IS NOT NULL)::bigint AS active_drivers,
    count(*) FILTER (WHERE session.target_driver_id IS NOT NULL)::bigint AS targeted_bookings
FROM rides AS r
LEFT JOIN bid_sessions AS session ON session.id = r.bid_session_id
WHERE r.created_at >= sqlc.arg('period_start')::timestamptz
  AND r.created_at < sqlc.arg('period_end')::timestamptz;

-- name: ListAdminOverviewBuckets :many
SELECT
    bucket.started_at::timestamptz AS started_at,
    count(r.id)::bigint AS trips,
    COALESCE(sum(r.fare_amount) FILTER (WHERE r.status = 'completed'), 0)::bigint AS revenue_amount
FROM generate_series(
    sqlc.arg('period_start')::timestamptz,
    sqlc.arg('period_end')::timestamptz - make_interval(secs => sqlc.arg('bucket_seconds')::double precision),
    make_interval(secs => sqlc.arg('bucket_seconds')::double precision)
) AS bucket(started_at)
LEFT JOIN rides AS r
    ON r.created_at >= bucket.started_at
   AND r.created_at < bucket.started_at + make_interval(secs => sqlc.arg('bucket_seconds')::double precision)
GROUP BY bucket.started_at
ORDER BY bucket.started_at;

-- name: GetAdminLiveCounts :one
SELECT
    (SELECT count(*) FROM rides
     WHERE status IN ('requested', 'assigned', 'accepted', 'arrived', 'in_transit'))::bigint AS active_rides,
    (SELECT count(*) FROM driver_profiles
     WHERE is_online = true
       AND online_last_seen_at >= sqlc.arg('online_since')::timestamptz)::bigint AS online_drivers;
