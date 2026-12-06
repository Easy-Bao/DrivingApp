package storage

import "context"

type ObjectStore interface {
	Store(ctx context.Context, content []byte) (string, error)
	// Read returns content already checked against the size, checksum and
	// detected type recorded when it was stored.
	Read(ctx context.Context, key string, maxBytes int64) ([]byte, error)
	Delete(ctx context.Context, key string) error
}
