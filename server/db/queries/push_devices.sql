-- name: UpsertPushDevice :exec
INSERT INTO push_devices (token, user_id, platform)
VALUES (sqlc.arg('token'), sqlc.arg('user_id'), sqlc.arg('platform'))
ON CONFLICT (token) DO UPDATE
SET user_id = EXCLUDED.user_id,
    platform = EXCLUDED.platform,
    updated_at = CURRENT_TIMESTAMP;

-- name: PruneUserPushDevices :exec
DELETE FROM push_devices AS device
WHERE device.user_id = sqlc.arg('user_id')
  AND device.token NOT IN (
      SELECT recent.token
      FROM push_devices AS recent
      WHERE recent.user_id = sqlc.arg('user_id')
      ORDER BY recent.updated_at DESC
      LIMIT sqlc.arg('keep')::int
  );

-- name: DeleteUserPushDevice :exec
DELETE FROM push_devices
WHERE token = sqlc.arg('token')
  AND user_id = sqlc.arg('user_id');

-- name: DeletePushDevice :exec
DELETE FROM push_devices
WHERE token = sqlc.arg('token');

-- name: ListUserPushDevices :many
SELECT token, user_id, platform
FROM push_devices
WHERE user_id = ANY(sqlc.arg('user_ids')::int[])
ORDER BY user_id, updated_at DESC;

-- name: ClaimUnpushedNotifications :many
UPDATE notifications AS notification
SET pushed_at = CURRENT_TIMESTAMP
WHERE notification.id IN (
    SELECT pending.id
    FROM notifications AS pending
    WHERE pending.pushed_at IS NULL
    ORDER BY pending.id
    LIMIT sqlc.arg('limit')::int
    FOR UPDATE SKIP LOCKED
)
RETURNING notification.id, notification.user_id, notification.type,
    notification.title, notification.body, notification.created_at;

-- name: ListPushPoolDriverIDs :many
SELECT profile.user_id
FROM driver_profiles AS profile
JOIN users AS account ON account.id = profile.user_id
WHERE account.account_status = 'active'
  AND (
      account.is_verified = true
      OR sqlc.arg('allow_unverified_test_drivers')::boolean
  )
  AND profile.is_online = true
  AND profile.online_last_seen_at >= sqlc.arg('online_cutoff')::timestamptz
  AND profile.user_id <> sqlc.arg('exclude_driver_id')::int
  AND EXISTS (
      SELECT 1
      FROM driver_credit_accounts AS credit
      WHERE credit.driver_id = profile.user_id
        AND credit.balance >= sqlc.arg('min_credit_balance')::bigint
  )
  AND (
      SELECT COALESCE(SUM(active.passenger_count), 0)
      FROM rides AS active
      WHERE active.driver_id = profile.user_id
        AND active.status IN ('assigned', 'accepted', 'arrived', 'in_transit')
  ) + sqlc.arg('passenger_count')::bigint <= sqlc.arg('seat_limit')::bigint
  AND EXISTS (
      SELECT 1
      FROM push_devices AS device
      WHERE device.user_id = profile.user_id
  )
ORDER BY profile.online_last_seen_at DESC
LIMIT sqlc.arg('limit')::int;

-- name: CreateDeliveredNotification :exec
INSERT INTO notifications (user_id, type, title, body, pushed_at)
VALUES (
    sqlc.arg('user_id'), sqlc.arg('type'), sqlc.arg('title'), sqlc.arg('body'), CURRENT_TIMESTAMP
);
