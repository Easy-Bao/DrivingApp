package domain

import "context"

type guestLookupKey struct{}

// WithGuestLookup marks ctx as a lookup for someone who is not signed in.
// Providers answer such lookups with their cheapest form, so anonymous
// traffic cannot multiply paid map calls.
func WithGuestLookup(ctx context.Context) context.Context {
	return context.WithValue(ctx, guestLookupKey{}, true)
}

// IsGuestLookup reports whether ctx was marked by WithGuestLookup.
func IsGuestLookup(ctx context.Context) bool {
	guest, _ := ctx.Value(guestLookupKey{}).(bool)
	return guest
}
