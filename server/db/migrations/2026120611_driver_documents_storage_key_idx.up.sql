-- Lets the private object sweep tell whether a driver document is still referenced.
CREATE INDEX CONCURRENTLY IF NOT EXISTS driver_documents_storage_key_idx
    ON driver_documents (storage_key);
