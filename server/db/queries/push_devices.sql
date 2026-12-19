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
