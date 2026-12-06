-- Lets the private object sweep tell whether a chat picture is still referenced.
CREATE INDEX CONCURRENTLY IF NOT EXISTS chat_messages_image_key_idx
    ON chat_messages (image_key)
    WHERE image_key <> '';
