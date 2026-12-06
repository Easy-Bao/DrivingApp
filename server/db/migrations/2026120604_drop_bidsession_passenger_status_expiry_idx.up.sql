-- Every passenger lookup filters open sessions, which the unique
-- bidsession_passenger_id index already covers.
DROP INDEX CONCURRENTLY IF EXISTS bidsession_passenger_id_status_expires_at;
