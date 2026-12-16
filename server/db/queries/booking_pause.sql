-- name: ListPassengerCancellationsSince :many
SELECT
    accepted_at::timestamptz AS accepted_at,
    completed_at::timestamptz AS cancelled_at
FROM rides
WHERE passenger_id = sqlc.arg('passenger_id')
  AND status = 'cancelled'
  AND completed_at >= sqlc.arg('since')
  AND cancelled_by = passenger_id
  AND driver_id IS NOT NULL
  AND accepted_at IS NOT NULL
  AND cancellation_responsibility IN ('passenger_fault', 'pending_review')
ORDER BY completed_at DESC
LIMIT 64;
