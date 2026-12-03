package security

import (
	"context"
	"errors"
	"testing"
	"time"
)

type memoryRevocations struct {
	at  map[string]time.Time
	err error
}

func (store *memoryRevocations) RevokedAfter(_ context.Context, subject string) (time.Time, bool, error) {
	if store.err != nil {
		return time.Time{}, false, store.err
	}
	at, found := store.at[subject]
	return at, found, nil
}

func (store *memoryRevocations) RevokeBefore(_ context.Context, subject string, at time.Time, _ time.Duration) error {
	store.at[subject] = at
	return nil
}

func TestRevokedSubjectTokensAreRefused(t *testing.T) {
	store := &memoryRevocations{at: map[string]time.Time{}}
	manager := NewTokenManager("0123456789abcdef0123456789abcdef").WithAccessRevocations(store, nil)

	before, err := manager.IssueWithRole("7", RolePassenger)
	if err != nil {
		t.Fatalf("issue token: %v", err)
	}
	other, err := manager.IssueWithRole("8", RolePassenger)
	if err != nil {
		t.Fatalf("issue token: %v", err)
	}
	time.Sleep(1100 * time.Millisecond)
	if err := manager.RevokeSubject(context.Background(), "7"); err != nil {
		t.Fatalf("RevokeSubject() error = %v", err)
	}
	if _, err := manager.VerifyIdentity(before); !errors.Is(err, ErrInvalidToken) {
		t.Fatalf("token issued before revocation: err = %v", err)
	}
	if _, err := manager.VerifyIdentity(other); err != nil {
		t.Fatalf("another subject must stay signed in: %v", err)
	}
	after, err := manager.IssueWithRole("7", RolePassenger)
	if err != nil {
		t.Fatalf("issue token: %v", err)
	}
	if _, err := manager.VerifyIdentity(after); err != nil {
		t.Fatalf("token issued after revocation: %v", err)
	}

	store.err = errors.New("redis down")
	if _, err := manager.VerifyIdentity(before); err != nil {
		t.Fatalf("an unavailable revocation store must not refuse tokens: %v", err)
	}
}
