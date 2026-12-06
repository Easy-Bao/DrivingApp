ALTER TABLE rides
    ADD CONSTRAINT rides_bid_session_fk
    FOREIGN KEY (bid_session_id) REFERENCES bid_sessions (id) ON DELETE RESTRICT
    NOT VALID;
ALTER TABLE rides VALIDATE CONSTRAINT rides_bid_session_fk;
