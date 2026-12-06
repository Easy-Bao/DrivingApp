-- Lets the private object sweep tell whether an avatar is still referenced.
CREATE INDEX CONCURRENTLY IF NOT EXISTS passenger_profiles_avatar_storage_key_idx
    ON passenger_profiles (avatar_storage_key)
    WHERE avatar_storage_key IS NOT NULL;
