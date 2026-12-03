-- Rows written before these limits are left alone; new rows must meet them.
ALTER TABLE bid_sessions ADD CONSTRAINT bid_sessions_text_lengths_check CHECK (
    char_length(pickup_name) <= 255
    AND char_length(dropoff_name) <= 255
    AND (passenger_note IS NULL OR char_length(passenger_note) <= 500)
) NOT VALID;
