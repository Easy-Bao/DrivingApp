-- No query searches rides by waiting time; no-show checks read the ride by id.
DROP INDEX CONCURRENTLY IF EXISTS rides_waiting_until_idx;
