package minio

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"io"
	"net"
	"net/http"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	platformstorage "github.com/Easy-Bao/DrivingApp/server/internal/platform/storage"
	"github.com/jackc/pgx/v5"
	"github.com/jackc/pgx/v5/pgtype"
	"github.com/jackc/pgx/v5/pgxpool"
	miniosdk "github.com/minio/minio-go/v7"
	"github.com/minio/minio-go/v7/pkg/credentials"
)

const (
	MaxObjectBytes        = 10 << 20
	_objectKeyBytes       = 32
	_minioObjectKeyPrefix = "minio/v1/"
	_postgresObjectPrefix = "db/v1/"
	_objectCleanupTimeout = 5 * time.Second
)

type ObjectStore struct {
	client  *miniosdk.Client
	pool    *pgxpool.Pool
	queries *databasepostgres.Queries
	config  Config
}

var _ platformstorage.ObjectStore = (*ObjectStore)(nil)

func NewObjectStore(ctx context.Context, pool *pgxpool.Pool, config Config) (*ObjectStore, error) {
	if pool == nil {
		return nil, errors.New("postgresql pool is required")
	}
	if err := config.Validate(); err != nil {
		return nil, err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}

	transport, err := objectStoreTransport(config.Secure)
	if err != nil {
		return nil, err
	}
	client, err := miniosdk.New(config.Endpoint, &miniosdk.Options{
		Creds:     credentials.NewStaticV4(config.AccessKey, config.SecretKey, ""),
		Secure:    config.Secure,
		Transport: transport,
	})
	if err != nil {
		return nil, fmt.Errorf("create MinIO client: %w", err)
	}
	store := &ObjectStore{
		client:  client,
		pool:    pool,
		queries: databasepostgres.New(pool),
		config:  config,
	}
	if err := store.ensureBucket(ctx); err != nil {
		return nil, err
	}
	return store, nil
}

// The SDK waits half a minute to connect and a minute for response headers;
// a stalled object store would hold request goroutines that long.
func objectStoreTransport(secure bool) (*http.Transport, error) {
	transport, err := miniosdk.DefaultTransport(secure)
	if err != nil {
		return nil, fmt.Errorf("create MinIO transport: %w", err)
	}
	transport.DialContext = (&net.Dialer{Timeout: 3 * time.Second, KeepAlive: 30 * time.Second}).DialContext
	transport.TLSHandshakeTimeout = 5 * time.Second
	transport.ResponseHeaderTimeout = 10 * time.Second
	return transport, nil
}

func (store *ObjectStore) Store(ctx context.Context, content []byte) (string, error) {
	if err := store.validate(); err != nil {
		return "", err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return "", err
	}
	if len(content) == 0 || len(content) > MaxObjectBytes {
		return "", errors.New("private object has an invalid size")
	}
	checksum := sha256.Sum256(content)
	checksumText := hex.EncodeToString(checksum[:])
	contentType := http.DetectContentType(content)
	for range 3 {
		key, err := newMinIOObjectKey()
		if err != nil {
			return "", err
		}
		externalKey, err := newMinIOObjectKey()
		if err != nil {
			return "", err
		}

		if _, err := store.client.PutObject(
			ctx,
			store.config.Bucket,
			externalKey,
			bytes.NewReader(content),
			int64(len(content)),
			miniosdk.PutObjectOptions{ContentType: contentType},
		); err != nil {
			storeErr := fmt.Errorf("write private object to MinIO: %w", err)
			if cleanupErr := store.removeMinIOObject(context.WithoutCancel(ctx), externalKey); cleanupErr != nil {
				return "", errors.Join(
					storeErr,
					fmt.Errorf("clean up failed MinIO object write: %w", cleanupErr),
				)
			}
			return "", storeErr
		}
		err = store.queries.CreateExternalPrivateObject(ctx, databasepostgres.CreateExternalPrivateObjectParams{
			StorageKey:         key,
			ExternalStorageKey: externalKey,
			ContentType:        contentType,
			SizeBytes:          int64(len(content)),
			ChecksumSha256:     checksumText,
		})
		if err != nil {
			cleanupErr := store.removeMinIOObject(context.WithoutCancel(ctx), externalKey)
			if pgutil.IsUniqueViolation(err) && cleanupErr == nil {
				continue
			}
			metadataErr := fmt.Errorf("create external private object metadata: %w", err)
			if cleanupErr != nil {
				return "", errors.Join(
					metadataErr,
					fmt.Errorf("clean up MinIO object without metadata: %w", cleanupErr),
				)
			}
			return "", metadataErr
		}
		return key, nil
	}
	return "", errors.New("allocate unique MinIO object key")
}

func (store *ObjectStore) Read(ctx context.Context, key string, maxBytes int64) ([]byte, error) {
	if err := store.validate(); err != nil {
		return nil, err
	}
	if maxBytes <= 0 {
		return nil, errors.New("private object read limit must be positive")
	}
	if err := validateStorageObjectKey(key); err != nil {
		return nil, err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return nil, err
	}

	object, err := store.queries.GetPrivateObjectByStorageKey(ctx, key)
	if err != nil {
		return nil, fmt.Errorf("query private object: %w", err)
	}
	if object.SizeBytes <= 0 || object.SizeBytes > maxBytes || object.SizeBytes > MaxObjectBytes {
		return nil, errors.New("private object has an invalid size")
	}

	if object.ExternalStorageKey != "" {
		externalKey := object.ExternalStorageKey
		if err := validateStorageObjectKey(externalKey); err != nil {
			return nil, fmt.Errorf("private object has an invalid MinIO key: %w", err)
		}
		content, externalErr := store.readMinIO(ctx, externalKey, object.SizeBytes)
		if externalErr == nil {
			content, externalErr = validateContent(
				content,
				object.ContentType,
				object.SizeBytes,
				object.ChecksumSha256,
				maxBytes,
			)
			if externalErr == nil {
				return content, nil
			}
		}
		if err := ctx.Err(); err != nil {
			return nil, err
		}
		return nil, fmt.Errorf("read private object from MinIO: %w", externalErr)
	}
	return nil, errors.New("private object has no MinIO storage key")
}

func (store *ObjectStore) Delete(ctx context.Context, key string) error {
	if err := store.validate(); err != nil {
		return err
	}
	if err := validateStorageObjectKey(key); err != nil {
		return err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return err
	}

	object, err := store.queries.GetPrivateObjectByStorageKey(ctx, key)
	if errors.Is(err, pgx.ErrNoRows) {
		return nil
	}
	if err != nil {
		return fmt.Errorf("query private object before deletion: %w", err)
	}
	if object.ExternalStorageKey != "" {
		externalKey := object.ExternalStorageKey
		if err := validateStorageObjectKey(externalKey); err != nil {
			return fmt.Errorf("private object has an invalid MinIO key: %w", err)
		}
		if err := store.client.RemoveObject(ctx, store.config.Bucket, externalKey, miniosdk.RemoveObjectOptions{}); err != nil {
			return fmt.Errorf("delete private object from MinIO: %w", err)
		}
	}
	if err := store.queries.DeletePrivateObjectByStorageKey(ctx, key); err != nil {
		return fmt.Errorf("delete private object metadata: %w", err)
	}
	return nil
}

func (store *ObjectStore) MigrateLegacyObjects(ctx context.Context) (int64, error) {
	if err := store.validate(); err != nil {
		return 0, err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return 0, err
	}

	var migrated int64
	for {
		legacyObject, err := store.queries.GetNextPrivateObjectForExternalStorageMigration(ctx)
		if errors.Is(err, pgx.ErrNoRows) {
			return migrated, nil
		}
		if err != nil {
			return migrated, fmt.Errorf("find next PostgreSQL object to migrate: %w", err)
		}
		if !strings.HasPrefix(legacyObject.StorageKey, _postgresObjectPrefix) {
			return migrated, errors.New("pending private object does not use a PostgreSQL storage key")
		}
		content, err := store.readLegacyForMigration(ctx, legacyObject.StorageKey)
		if err != nil {
			return migrated, fmt.Errorf("read PostgreSQL object before migration: %w", err)
		}
		content, err = validateContent(
			content,
			legacyObject.ContentType,
			legacyObject.SizeBytes,
			legacyObject.ChecksumSha256,
			MaxObjectBytes,
		)
		if err != nil {
			return migrated, fmt.Errorf("validate PostgreSQL object before migration: %w", err)
		}
		if _, err := store.client.PutObject(
			ctx,
			store.config.Bucket,
			legacyObject.StorageKey,
			bytes.NewReader(content),
			int64(len(content)),
			miniosdk.PutObjectOptions{ContentType: legacyObject.ContentType},
		); err != nil {
			return migrated, fmt.Errorf("copy PostgreSQL object to MinIO: %w", err)
		}
		copiedContent, err := store.readMinIO(ctx, legacyObject.StorageKey, legacyObject.SizeBytes)
		if err != nil {
			return migrated, fmt.Errorf("verify copied MinIO object: %w", err)
		}
		if _, err := validateContent(
			copiedContent,
			legacyObject.ContentType,
			legacyObject.SizeBytes,
			legacyObject.ChecksumSha256,
			MaxObjectBytes,
		); err != nil {
			return migrated, fmt.Errorf("verify copied MinIO object integrity: %w", err)
		}
		updated, err := store.queries.SetPrivateObjectExternalStorageKey(ctx, databasepostgres.SetPrivateObjectExternalStorageKeyParams{
			ExternalStorageKey: legacyObject.StorageKey,
			ID:                 legacyObject.ID,
			SizeBytes:          legacyObject.SizeBytes,
			ChecksumSha256:     legacyObject.ChecksumSha256,
		})
		if err != nil {
			return migrated, fmt.Errorf("mark PostgreSQL object as copied to MinIO: %w", err)
		}
		if updated == 0 {
			current, err := store.queries.GetPrivateObjectByStorageKey(ctx, legacyObject.StorageKey)
			if err != nil || current.ExternalStorageKey != legacyObject.StorageKey {
				return migrated, fmt.Errorf("mark copied MinIO object: metadata changed during migration")
			}
			continue
		}
		migrated++
	}
}

func (store *ObjectStore) VerifyExternalObjects(ctx context.Context) (int64, error) {
	if err := store.validate(); err != nil {
		return 0, err
	}
	if ctx == nil {
		ctx = context.Background()
	}
	if err := ctx.Err(); err != nil {
		return 0, err
	}

	var verified int64
	var afterID int64
	for {
		object, err := store.queries.GetNextExternalPrivateObjectForVerification(ctx, afterID)
		if errors.Is(err, pgx.ErrNoRows) {
			break
		}
		if err != nil {
			return verified, fmt.Errorf("find next external private object to verify: %w", err)
		}
		if err := validateStorageObjectKey(object.StorageKey); err != nil {
			return verified, fmt.Errorf("private object has an invalid storage key: %w", err)
		}
		if err := validateStorageObjectKey(object.ExternalStorageKey); err != nil {
			return verified, fmt.Errorf("private object has an invalid MinIO key: %w", err)
		}
		content, err := store.readMinIO(ctx, object.ExternalStorageKey, object.SizeBytes)
		if err != nil {
			return verified, fmt.Errorf("read MinIO object for verification: %w", err)
		}
		if _, err := validateContent(
			content,
			object.ContentType,
			object.SizeBytes,
			object.ChecksumSha256,
			MaxObjectBytes,
		); err != nil {
			return verified, fmt.Errorf("verify MinIO object integrity: %w", err)
		}
		updated, err := store.queries.SetPrivateObjectExternalStorageVerifiedAt(ctx, databasepostgres.SetPrivateObjectExternalStorageVerifiedAtParams{
			ID:                 object.ID,
			ExternalStorageKey: object.ExternalStorageKey,
			SizeBytes:          object.SizeBytes,
			ChecksumSha256:     object.ChecksumSha256,
		})
		if err != nil {
			return verified, fmt.Errorf("record MinIO object verification: %w", err)
		}
		if updated != 1 {
			return verified, errors.New("private object metadata changed during verification")
		}
		verified++
		afterID = object.ID
	}

	pending, err := store.queries.CountPrivateObjectsPendingExternalStorage(ctx)
	if err != nil {
		return verified, fmt.Errorf("count unverified private objects: %w", err)
	}
	if pending != 0 {
		return verified, fmt.Errorf("%d private objects still need MinIO migration or verification", pending)
	}
	return verified, nil
}

func (store *ObjectStore) ensureBucket(ctx context.Context) error {
	exists, err := store.client.BucketExists(ctx, store.config.Bucket)
	if err != nil {
		return fmt.Errorf("check MinIO bucket: %w", err)
	}
	if exists {
		return nil
	}
	if err := store.client.MakeBucket(ctx, store.config.Bucket, miniosdk.MakeBucketOptions{}); err != nil {
		exists, checkErr := store.client.BucketExists(ctx, store.config.Bucket)
		if checkErr != nil || !exists {
			return errors.Join(
				fmt.Errorf("create MinIO bucket: %w", err),
				checkErr,
			)
		}
	}
	return nil
}

func (store *ObjectStore) removeMinIOObject(ctx context.Context, key string) error {
	cleanupContext, cancel := context.WithTimeout(ctx, _objectCleanupTimeout)
	defer cancel()
	if err := store.client.RemoveObject(cleanupContext, store.config.Bucket, key, miniosdk.RemoveObjectOptions{}); err != nil {
		return fmt.Errorf("delete MinIO object: %w", err)
	}
	return nil
}

func (store *ObjectStore) readMinIO(ctx context.Context, key string, expectedSize int64) ([]byte, error) {
	object, err := store.client.GetObject(ctx, store.config.Bucket, key, miniosdk.GetObjectOptions{})
	if err != nil {
		return nil, fmt.Errorf("open MinIO object: %w", err)
	}
	defer object.Close()

	// Reading exactly the recorded size and then probing for one more byte
	// checks the length without a separate metadata request.
	if expectedSize <= 0 || expectedSize > MaxObjectBytes {
		return nil, errors.New("MinIO object has an invalid size")
	}
	content := make([]byte, expectedSize)
	if _, err := io.ReadFull(object, content); err != nil {
		if errors.Is(err, io.EOF) || errors.Is(err, io.ErrUnexpectedEOF) {
			return nil, errors.New("MinIO object size does not match its metadata")
		}
		return nil, fmt.Errorf("read MinIO object: %w", err)
	}
	var extra [1]byte
	if n, err := object.Read(extra[:]); n > 0 || (err != nil && !errors.Is(err, io.EOF)) {
		if n > 0 {
			return nil, errors.New("MinIO object size does not match its metadata")
		}
		return nil, fmt.Errorf("verify MinIO object end: %w", err)
	}
	return content, nil
}

func (store *ObjectStore) validate() error {
	if store == nil || store.client == nil || store.pool == nil || store.queries == nil {
		return errors.New("MinIO object store is not configured")
	}
	return nil
}

func (store *ObjectStore) readLegacyForMigration(ctx context.Context, key string) ([]byte, error) {
	var content []byte
	err := store.pool.QueryRow(ctx, `
SELECT content
FROM private_objects
WHERE storage_key = $1
  AND external_storage_key IS NULL`, key).Scan(&content)
	if err != nil {
		return nil, err
	}
	return content, nil
}

func validateContent(content []byte, contentType string, sizeBytes int64, checksumText string, maxBytes int64) ([]byte, error) {
	invalidSize := sizeBytes <= 0 || sizeBytes > maxBytes || sizeBytes > MaxObjectBytes
	contentSizeMismatch := int64(len(content)) != sizeBytes
	if invalidSize || contentSizeMismatch {
		return nil, errors.New("private object has an invalid size")
	}
	checksum := sha256.Sum256(content)
	if !strings.EqualFold(checksumText, hex.EncodeToString(checksum[:])) {
		return nil, errors.New("private object failed integrity validation")
	}
	if contentType != http.DetectContentType(content) {
		return nil, errors.New("private object failed content validation")
	}
	return content, nil
}

func validateStorageObjectKey(key string) error {
	if !strings.HasPrefix(key, _minioObjectKeyPrefix) && !strings.HasPrefix(key, _postgresObjectPrefix) {
		return errors.New("invalid private object key")
	}
	separator := strings.LastIndexByte(key, '/')
	encoded := key[separator+1:]
	if len(encoded) != _objectKeyBytes*2 || encoded != strings.ToLower(encoded) {
		return errors.New("invalid private object key")
	}
	decoded, err := hex.DecodeString(encoded)
	if err != nil || len(decoded) != _objectKeyBytes {
		return errors.New("invalid private object key")
	}
	return nil
}

func newMinIOObjectKey() (string, error) {
	random := make([]byte, _objectKeyBytes)
	if _, err := rand.Read(random); err != nil {
		return "", fmt.Errorf("generate MinIO object key: %w", err)
	}
	return _minioObjectKeyPrefix + hex.EncodeToString(random), nil
}

const (
	_orphanGracePeriod = 24 * time.Hour
	_orphanBatchSize   = 100
	_orphanMaxBatches  = 10
	// Bounds the joined error so one bad sweep cannot flood the log.
	_orphanReportedFailures = 5
)

// SweepOrphans removes objects that no avatar, driver document or chat
// message has referenced for a day. Uploads store the object before the row
// that points at it, so a crash or failed cleanup between the two would
// otherwise keep the object forever.
func (store *ObjectStore) SweepOrphans(ctx context.Context) (int64, error) {
	if err := store.validate(); err != nil {
		return 0, err
	}
	cutoff := pgtype.Timestamptz{Time: time.Now().UTC().Add(-_orphanGracePeriod), Valid: true}
	var removed int64
	var afterID int64
	var failures []error
	for range _orphanMaxBatches {
		ids, err := store.queries.ListOrphanedPrivateObjects(ctx, databasepostgres.ListOrphanedPrivateObjectsParams{
			AfterID:       afterID,
			CreatedBefore: cutoff,
			BatchSize:     _orphanBatchSize,
		})
		if err != nil {
			failures = append(failures, fmt.Errorf("list orphaned private objects: %w", err))
			break
		}
		for _, id := range ids {
			afterID = id
			deleted, err := store.deleteOrphan(ctx, id, cutoff)
			if err != nil {
				if ctxErr := ctx.Err(); ctxErr != nil {
					return removed, ctxErr
				}
				// One object that cannot be removed must not stall the rest.
				if len(failures) < _orphanReportedFailures {
					failures = append(failures, err)
				}
				continue
			}
			if deleted {
				removed++
			}
		}
		if len(ids) < _orphanBatchSize {
			break
		}
	}
	return removed, errors.Join(failures...)
}

// deleteOrphan commits the metadata deletion only after the object is gone,
// so a failed object delete leaves the row for the next sweep to retry.
func (store *ObjectStore) deleteOrphan(ctx context.Context, id int64, cutoff pgtype.Timestamptz) (bool, error) {
	tx, err := store.pool.Begin(ctx)
	if err != nil {
		return false, fmt.Errorf("begin orphaned private object deletion: %w", err)
	}
	defer func() { _ = tx.Rollback(context.WithoutCancel(ctx)) }()
	externalKey, err := store.queries.WithTx(tx).DeleteOrphanedPrivateObject(ctx, databasepostgres.DeleteOrphanedPrivateObjectParams{
		ID:            id,
		CreatedBefore: cutoff,
	})
	if errors.Is(err, pgx.ErrNoRows) {
		return false, nil
	}
	if err != nil {
		return false, fmt.Errorf("delete orphaned private object metadata: %w", err)
	}
	if err := validateStorageObjectKey(externalKey); err != nil {
		return false, fmt.Errorf("orphaned private object has an invalid MinIO key: %w", err)
	}
	if err := store.removeMinIOObject(ctx, externalKey); err != nil {
		return false, fmt.Errorf("delete orphaned private object: %w", err)
	}
	if err := tx.Commit(ctx); err != nil {
		return false, fmt.Errorf("commit orphaned private object deletion: %w", err)
	}
	return true, nil
}
