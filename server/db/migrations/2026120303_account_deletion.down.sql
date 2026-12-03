-- Deleted accounts were already cleared of personal data, so they stay
-- unusable as suspended accounts.
UPDATE users SET account_status = 'suspended' WHERE account_status = 'deleted';
ALTER TABLE users DROP CONSTRAINT users_account_status_check;
ALTER TABLE users ADD CONSTRAINT users_account_status_check
    CHECK (account_status IN ('active', 'suspended'));
