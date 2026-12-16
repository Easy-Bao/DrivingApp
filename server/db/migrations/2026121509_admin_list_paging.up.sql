CREATE INDEX IF NOT EXISTS user_role_created_at_id
    ON users (role, created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS ride_created_at_id
    ON rides (created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS ridesettlement_created_at_id
    ON ride_settlements (created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS walletledger_created_at_id
    ON wallet_ledgers (created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS review_created_at_id
    ON reviews (created_at DESC, id DESC);

CREATE INDEX IF NOT EXISTS passengerreview_created_at_id
    ON passenger_reviews (created_at DESC, id DESC);
