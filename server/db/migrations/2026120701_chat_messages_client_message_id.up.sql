-- A constant default keeps this a catalog-only change on existing rows.
ALTER TABLE chat_messages
    ADD COLUMN IF NOT EXISTS client_message_id text NOT NULL DEFAULT '';
