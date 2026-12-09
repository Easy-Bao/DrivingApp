ALTER TABLE bid_sessions DROP CONSTRAINT IF EXISTS bid_sessions_fare_discount_check;
ALTER TABLE bid_sessions DROP COLUMN IF EXISTS fare_discount;
