-- name: QueueAnnouncementNotifications :execrows
INSERT INTO notifications (user_id, type, title, body)
SELECT account.id, 'announcement', sqlc.arg('title')::text, sqlc.arg('body')::text
FROM users AS account
WHERE account.role = ANY(sqlc.arg('roles')::text[])
  AND account.account_status = 'active';

-- name: CreateAnnouncement :one
INSERT INTO announcements (audience, title, body, recipient_count, sent_by)
VALUES (
    sqlc.arg('audience'),
    sqlc.arg('title'),
    sqlc.arg('body'),
    sqlc.arg('recipient_count'),
    sqlc.arg('sent_by')
)
RETURNING id, created_at;

-- name: ListAnnouncements :many
SELECT
    announcement.id,
    announcement.audience,
    announcement.title,
    announcement.body,
    announcement.recipient_count,
    announcement.created_at,
    COALESCE(sender.name, '')::text AS sent_by_name
FROM announcements AS announcement
LEFT JOIN users AS sender ON sender.id = announcement.sent_by
ORDER BY announcement.created_at DESC, announcement.id DESC
LIMIT sqlc.arg('limit')::int;
