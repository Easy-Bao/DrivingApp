-- name: UpsertChatRoom :exec
INSERT INTO chat_rooms (room_id, passenger_id, driver_id)
VALUES ($1, $2, $3)
ON CONFLICT (room_id) DO NOTHING;

-- name: MigrateChatRoomState :exec
INSERT INTO chat_rooms (
    room_id, passenger_id, driver_id, locked, passenger_read_through, driver_read_through
)
VALUES (
    $1,
    $2,
    $3,
    $4,
    sqlc.narg('passenger_read_through')::timestamptz,
    sqlc.narg('driver_read_through')::timestamptz
)
ON CONFLICT (room_id) DO UPDATE
SET locked = chat_rooms.locked OR EXCLUDED.locked,
    passenger_read_through = CASE
        WHEN chat_rooms.passenger_read_through IS NULL THEN EXCLUDED.passenger_read_through
        WHEN EXCLUDED.passenger_read_through IS NULL THEN chat_rooms.passenger_read_through
        ELSE GREATEST(chat_rooms.passenger_read_through, EXCLUDED.passenger_read_through)
    END,
    driver_read_through = CASE
        WHEN chat_rooms.driver_read_through IS NULL THEN EXCLUDED.driver_read_through
        WHEN EXCLUDED.driver_read_through IS NULL THEN chat_rooms.driver_read_through
        ELSE GREATEST(chat_rooms.driver_read_through, EXCLUDED.driver_read_through)
    END,
    updated_at = CURRENT_TIMESTAMP;

-- name: GetChatRoom :one
SELECT room_id, passenger_id, driver_id, locked, passenger_read_through, driver_read_through, created_at, updated_at
FROM chat_rooms
WHERE room_id = $1
LIMIT 1;

-- name: LockChatRoomForAppend :one
SELECT room_id, passenger_id, driver_id, locked, passenger_read_through, driver_read_through
FROM chat_rooms
WHERE room_id = $1
LIMIT 1
FOR UPDATE;

-- name: InsertChatMessage :exec
INSERT INTO chat_messages (id, room_id, sender_id, body, image_key, created_at, client_message_id)
VALUES ($1, $2, $3, $4, $5, $6, $7)
ON CONFLICT (id) DO NOTHING;

-- name: ListChatMessagesByRoom :many
SELECT id, room_id, sender_id, body, image_key, created_at, client_message_id
FROM (
    SELECT id, room_id, sender_id, body, image_key, created_at, client_message_id
    FROM chat_messages
    WHERE room_id = $1
    ORDER BY created_at DESC, id DESC
    LIMIT sqlc.arg('limit')::int
) AS recent
ORDER BY created_at ASC, id ASC;

-- name: GetChatMessageByRoomAndID :one
SELECT id, room_id, sender_id, body, image_key, created_at, client_message_id
FROM chat_messages
WHERE room_id = $1
  AND id = $2
LIMIT 1;

-- name: LockChatRoom :exec
UPDATE chat_rooms
SET locked = true,
    updated_at = CURRENT_TIMESTAMP
WHERE room_id = $1;

-- name: MarkChatRoomRead :exec
UPDATE chat_rooms
SET passenger_read_through = CASE
        WHEN passenger_id = sqlc.arg('user_id')::text THEN
            CASE
                WHEN passenger_read_through IS NULL OR passenger_read_through < sqlc.arg('read_through')::timestamptz
                THEN sqlc.arg('read_through')::timestamptz
                ELSE passenger_read_through
            END
        ELSE passenger_read_through
    END,
    driver_read_through = CASE
        WHEN driver_id = sqlc.arg('user_id')::text THEN
            CASE
                WHEN driver_read_through IS NULL OR driver_read_through < sqlc.arg('read_through')::timestamptz
                THEN sqlc.arg('read_through')::timestamptz
                ELSE driver_read_through
            END
        ELSE driver_read_through
    END,
    updated_at = CURRENT_TIMESTAMP
WHERE room_id = sqlc.arg('room_id')::text;

-- name: ListChatMessagesBefore :many
SELECT id, room_id, sender_id, body, image_key, created_at, client_message_id
FROM (
    SELECT message.id, message.room_id, message.sender_id, message.body,
        message.image_key, message.created_at, message.client_message_id
    FROM chat_messages AS message
    JOIN chat_messages AS anchor
        ON anchor.room_id = message.room_id
       AND anchor.id = sqlc.arg('before_id')::text
    WHERE message.room_id = sqlc.arg('room_id')::text
      AND (message.created_at, message.id) < (anchor.created_at, anchor.id)
    ORDER BY message.created_at DESC, message.id DESC
    LIMIT sqlc.arg('limit')::int
) AS page
ORDER BY created_at ASC, id ASC;

-- name: GetChatUnreadSummary :one
SELECT
    count(*) FILTER (
        WHERE message.created_at > GREATEST(
            COALESCE(
                CASE
                    WHEN room.passenger_id = sqlc.arg('reader_id')::text THEN room.passenger_read_through
                    ELSE room.driver_read_through
                END,
                '-infinity'::timestamptz
            ),
            sqlc.narg('after')::timestamptz
        )
    )::int AS unread_count,
    max(message.created_at)::timestamptz AS latest_peer_message_at
FROM chat_rooms AS room
JOIN chat_messages AS message ON message.room_id = room.room_id
WHERE room.room_id = sqlc.arg('room_id')::text
  AND message.sender_id <> sqlc.arg('reader_id')::text;
