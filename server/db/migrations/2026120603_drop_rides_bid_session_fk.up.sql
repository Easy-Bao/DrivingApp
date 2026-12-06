-- rides_session_booking_reference_fkey already checks the session, because
-- every ride carries a booking reference; the second check doubled the work.
ALTER TABLE rides DROP CONSTRAINT IF EXISTS rides_bid_session_fk;
