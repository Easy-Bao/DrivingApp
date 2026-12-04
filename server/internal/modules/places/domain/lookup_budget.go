package domain

import "context"

type guestLookupKey struct{}

func WithGuestLookup(ctx context.Context) context.Context {
	return context.WithValue(ctx, guestLookupKey{}, true)
}

func IsGuestLookup(ctx context.Context) bool {
	guest, _ := ctx.Value(guestLookupKey{}).(bool)
	return guest
}
