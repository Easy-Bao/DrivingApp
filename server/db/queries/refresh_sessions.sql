-- name: CreateRefreshSession :exec
INSERT INTO refresh_sessions (user_id, token_hash, expires_at)
VALUES ($1, $2, $3);

-- name: GetActiveRefreshSession :one
SELECT id, user_id, token_hash, expires_at
FROM refresh_sessions
WHERE token_hash = sqlc.arg('token_hash')
  AND (revoked_at IS NULL OR rotation_grace_until > sqlc.arg('now'))
  AND expires_at > sqlc.arg('now')
LIMIT 1;

-- name: GetActiveRefreshSessionForUpdate :one
SELECT id, user_id, token_hash, expires_at, family_id
FROM refresh_sessions
WHERE token_hash = sqlc.arg('token_hash')
  AND (revoked_at IS NULL OR rotation_grace_until > sqlc.arg('now'))
  AND expires_at > sqlc.arg('now')
LIMIT 1
FOR UPDATE;

-- name: RevokeRefreshSessionByID :execrows
UPDATE refresh_sessions
SET revoked_at = $2,
    last_used_at = $2,
    rotation_grace_until = COALESCE(
        rotation_grace_until,
        $2::timestamptz + INTERVAL '30 seconds'
    )
WHERE id = $1
  AND (revoked_at IS NULL OR rotation_grace_until > $2);

-- name: CreateRotatedRefreshSession :exec
INSERT INTO refresh_sessions (user_id, token_hash, expires_at, family_id)
VALUES ($1, $2, $3, $4);

-- name: RevokeOtherRefreshSessionsInFamily :exec
-- A rotation leaves one live session per family. Siblings minted by a
-- concurrent retry inside the grace window keep a short grace of their own,
-- so a client that stored either response can still finish its next refresh.
UPDATE refresh_sessions
SET revoked_at = sqlc.arg('now'),
    rotation_grace_until = COALESCE(
        rotation_grace_until,
        sqlc.arg('now')::timestamptz + INTERVAL '30 seconds'
    )
WHERE family_id = sqlc.arg('family_id')
  AND id <> sqlc.arg('keep_id')
  AND revoked_at IS NULL;

-- name: RevokeRefreshSessionFamilyByTokenHash :execrows
-- Logout and refresh token reuse both end every session descended from the
-- presented token, so a copied token cannot outlive the device that signed out.
UPDATE refresh_sessions
SET revoked_at = COALESCE(revoked_at, sqlc.arg('now')),
    rotation_grace_until = NULL
WHERE family_id = (
        SELECT family.family_id
        FROM refresh_sessions AS family
        WHERE family.token_hash = sqlc.arg('token_hash')
    )
  AND (revoked_at IS NULL OR rotation_grace_until IS NOT NULL);

-- name: RevokeUserRefreshSessions :exec
UPDATE refresh_sessions
SET revoked_at = $2,
    rotation_grace_until = NULL
WHERE user_id = $1
  AND (revoked_at IS NULL OR rotation_grace_until IS NOT NULL);

-- name: DeleteExpiredRefreshSessions :execrows
-- Each branch walks its own index, and SKIP LOCKED lets several API
-- instances prune at once without waiting on each other's batches.
WITH expired AS (
    SELECT id
    FROM refresh_sessions
    WHERE expires_at <= sqlc.arg('now')::timestamptz
    ORDER BY expires_at
    LIMIT sqlc.arg('limit')::int
    FOR UPDATE SKIP LOCKED
), revoked AS (
    SELECT id
    FROM refresh_sessions
    WHERE revoked_at IS NOT NULL
      AND revoked_at <= sqlc.arg('revoked_before')::timestamptz
    ORDER BY revoked_at
    LIMIT sqlc.arg('limit')::int
    FOR UPDATE SKIP LOCKED
)
DELETE FROM refresh_sessions
WHERE id IN (SELECT id FROM expired UNION SELECT id FROM revoked);
