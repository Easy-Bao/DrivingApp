-- name: CreateAuditEvent :one
INSERT INTO audit_events (
    actor_id,
    action,
    target_type,
    target_id,
    outcome,
    request_id
)
VALUES (
    sqlc.arg('actor_id'),
    sqlc.arg('action'),
    sqlc.arg('target_type'),
    sqlc.arg('target_id'),
    sqlc.arg('outcome'),
    sqlc.arg('request_id')
)
RETURNING id, actor_id, action, target_type, target_id, outcome, request_id, created_at;

-- name: RecordAdminAuditEvent :exec
INSERT INTO audit_events (
    actor_id,
    action,
    target_type,
    target_id,
    outcome,
    request_id
)
VALUES (
    sqlc.arg('actor_id'),
    sqlc.arg('action'),
    sqlc.arg('target_type'),
    sqlc.narg('target_id'),
    sqlc.arg('outcome'),
    sqlc.arg('request_id')
)
ON CONFLICT (request_id) DO NOTHING;

-- name: ListAdminAuditEvents :many
SELECT
    event.id,
    event.actor_id,
    COALESCE(NULLIF(actor.name, ''), actor.email, '')::text AS actor_name,
    actor.role AS actor_role,
    event.action,
    event.target_type,
    COALESCE(event.target_id, '')::text AS target_id,
    event.outcome,
    event.created_at
FROM audit_events AS event
JOIN users AS actor ON actor.id = event.actor_id
WHERE (NOT sqlc.arg(admins_only)::boolean OR actor.role = 'admin')
  AND (
      sqlc.narg(cursor_at)::timestamptz IS NULL
      OR (event.created_at, event.id) < (sqlc.narg(cursor_at)::timestamptz, sqlc.narg(cursor_id)::bigint)
  )
  AND (
      sqlc.arg(search)::text = ''
      OR COALESCE(NULLIF(actor.name, ''), actor.email, '') ILIKE sqlc.arg(search)::text
      OR event.action ILIKE sqlc.arg(search)::text
      OR event.target_type ILIKE sqlc.arg(search)::text
      OR COALESCE(event.target_id, '') ILIKE sqlc.arg(search)::text
      OR event.id = sqlc.arg(search_id)::bigint
      OR (sqlc.arg(search_id)::bigint > 0 AND event.target_id = sqlc.arg(search_id)::bigint::text)
  )
ORDER BY event.created_at DESC, event.id DESC
LIMIT sqlc.arg(row_limit)::int;
