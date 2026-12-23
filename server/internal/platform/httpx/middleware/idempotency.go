package middleware

import (
	"bytes"
	"context"
	"crypto/rand"
	"crypto/sha256"
	"encoding/hex"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"log/slog"
	"mime"
	"net/http"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type Idempotency struct {
	store       IdempotencyStore
	expiration  time.Duration
	lockTimeout time.Duration
	logger      *slog.Logger
}

const _maxIdempotencyBodyBytes int64 = 10 << 20

// Responses above this limit are sent but not cached for replay.
const _maxIdempotentResponseBytes = 1 << 20

// Keep the lock TTL longer than the normal HTTP write deadline.
const _defaultIdempotencyLockTimeout = 20 * time.Second

// Stored records are a JSON header line followed by the raw response body,
// avoiding the base64 expansion of a JSON byte field.
var _idempotentRecordPrefix = []byte("idempotency-record-v2\n")

const _defaultIdempotencyExpiration = 10 * time.Minute

type IdempotencyOption func(*Idempotency)

type IdempotencyDependencies struct {
	Store IdempotencyStore
}

func WithIdempotencyExpiration(expiration time.Duration) IdempotencyOption {
	return func(idempotency *Idempotency) {
		if expiration > 0 {
			idempotency.expiration = expiration
		}
	}
}

func NewIdempotency(
	dependencies IdempotencyDependencies,
	options ...IdempotencyOption,
) *Idempotency {
	idempotency := &Idempotency{
		store:       dependencies.Store,
		expiration:  _defaultIdempotencyExpiration,
		lockTimeout: _defaultIdempotencyLockTimeout,
		logger:      slog.Default(),
	}
	for _, option := range options {
		if option != nil {
			option(idempotency)
		}
	}
	return idempotency
}

func (idempotency *Idempotency) WithLogger(logger *slog.Logger) *Idempotency {
	if idempotency != nil && logger != nil {
		idempotency.logger = logger
	}
	return idempotency
}

func (idempotency *Idempotency) Middleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		if idempotency == nil {
			next.ServeHTTP(writer, request)
			return
		}
		if idempotency.store == nil || !isStateChangingMethod(request.Method) {
			next.ServeHTTP(writer, request)
			return
		}
		idempotencyKey := strings.TrimSpace(request.Header.Get("Idempotency-Key"))
		if idempotencyKey == "" {
			next.ServeHTTP(writer, request)
			return
		}
		if !validIdempotencyKey(idempotencyKey) {
			writeSecurityError(writer, http.StatusBadRequest, "invalid idempotency key")
			return
		}

		var body []byte
		if request.Body != nil {
			request.Body = http.MaxBytesReader(writer, request.Body, _maxIdempotencyBodyBytes)
			var err error
			body, err = io.ReadAll(request.Body)
			if err != nil {
				if _, ok := errors.AsType[*http.MaxBytesError](err); ok {
					writeSecurityError(writer, http.StatusRequestEntityTooLarge, "request body is too large")
					return
				}
				writeSecurityError(writer, http.StatusBadRequest, "failed to read request body")
				return
			}
		}
		request.Body = io.NopCloser(bytes.NewReader(body))
		fingerprint := requestFingerprint(request, body)
		// Keep keys caller-scoped so the fingerprint rejects reuse across routes.
		baseKey := "idempotency:" + authorizationScope(request) + ":" + idempotencyKey
		resultKey := baseKey + ":result"
		lockKey := baseKey + ":lock"

		cached, err := idempotency.store.Get(request.Context(), resultKey)
		if err != nil {
			writeProtectionUnavailable(writer)
			return
		}
		if len(cached) > 0 {
			replayIdempotentResponse(writer, cached, fingerprint)
			return
		}
		lockToken, err := newLockToken()
		if err != nil {
			writeProtectionUnavailable(writer)
			return
		}
		acquired, err := idempotency.store.SetNX(
			request.Context(),
			lockKey,
			lockToken,
			idempotency.lockTimeout,
		)
		if err != nil {
			writeProtectionUnavailable(writer)
			return
		}
		if !acquired {
			writeIdempotencyConflict(writer, "request_in_progress", "request with this idempotency key is already in progress")
			return
		}
		keepLock := false
		defer func() {
			if !keepLock {
				idempotency.releaseLock(request, lockKey, lockToken)
			}
		}()

		// A concurrent request may have cached the result before we acquired the lock.
		cached, err = idempotency.store.Get(request.Context(), resultKey)
		if err != nil {
			writeProtectionUnavailable(writer)
			return
		}
		if len(cached) > 0 {
			replayIdempotentResponse(writer, cached, fingerprint)
			return
		}

		capture := &idempotentResponseWriter{ResponseWriter: writer}
		next.ServeHTTP(capture, request)
		if !capture.uncacheable && capture.status >= http.StatusOK && capture.status < http.StatusMultipleChoices {
			record, encodeErr := encodeIdempotentResponse(idempotentResponse{
				Fingerprint: fingerprint,
				Status:      capture.status,
				Headers:     cloneHeaders(capture.Header()),
				Body:        capture.body.Bytes(),
			})
			if encodeErr != nil {
				idempotency.log().ErrorContext(request.Context(), "encode idempotency response failed", "error", encodeErr)
				return
			}
			resultContext, cancel := context.WithTimeout(context.WithoutCancel(request.Context()), time.Second)
			setErr := idempotency.store.Set(
				resultContext,
				resultKey,
				record,
				idempotency.expiration,
			)
			cancel()
			if setErr != nil {
				// Keep the lock until expiry to prevent an immediate retry from rerunning the command.
				keepLock = true
				idempotency.log().WarnContext(
					request.Context(),
					"store idempotency response failed",
					"error",
					setErr,
					"key_hash",
					hashIdempotencyKey(idempotencyKey),
				)
			}
		}
	})
}

func (idempotency *Idempotency) releaseLock(request *http.Request, key string, token []byte) {
	if request == nil {
		return
	}
	ctx := request.Context()
	if ctx == nil {
		ctx = context.Background()
	}
	cleanupContext, cancel := context.WithTimeout(context.WithoutCancel(ctx), time.Second)
	defer cancel()
	if err := idempotency.store.DeleteIfValue(cleanupContext, key, token); err != nil {
		idempotency.log().WarnContext(
			ctx,
			"release idempotency lock failed",
			"error",
			err,
			"key_hash",
			hashIdempotencyKey(request.Header.Get("Idempotency-Key")),
		)
	}
}

func (idempotency *Idempotency) log() *slog.Logger {
	if idempotency != nil && idempotency.logger != nil {
		return idempotency.logger
	}
	return slog.Default()
}

type idempotentResponse struct {
	Fingerprint string              `json:"fingerprint"`
	Status      int                 `json:"status"`
	Headers     map[string][]string `json:"headers"`
	Body        []byte              `json:"body,omitempty"`
}

func encodeIdempotentResponse(response idempotentResponse) ([]byte, error) {
	header, err := json.Marshal(idempotentResponse{
		Fingerprint: response.Fingerprint,
		Status:      response.Status,
		Headers:     response.Headers,
	})
	if err != nil {
		return nil, err
	}
	record := make([]byte, 0, len(_idempotentRecordPrefix)+len(header)+1+len(response.Body))
	record = append(record, _idempotentRecordPrefix...)
	record = append(record, header...)
	record = append(record, '\n')
	return append(record, response.Body...), nil
}

func decodeIdempotentResponse(encoded []byte) (idempotentResponse, error) {
	var response idempotentResponse
	rest, ok := bytes.CutPrefix(encoded, _idempotentRecordPrefix)
	if !ok {
		// Accept unprefixed JSON records for compatibility with the legacy cache format.
		err := json.Unmarshal(encoded, &response)
		return response, err
	}
	header, body, found := bytes.Cut(rest, []byte{'\n'})
	if !found {
		return response, errors.New("idempotency record has no header terminator")
	}
	if err := json.Unmarshal(header, &response); err != nil {
		return response, err
	}
	response.Body = body
	return response, nil
}

type idempotentResponseWriter struct {
	http.ResponseWriter
	body        bytes.Buffer
	status      int
	uncacheable bool
}

func (writer *idempotentResponseWriter) WriteHeader(status int) {
	if writer.status != 0 {
		return
	}
	writer.status = status
	writer.ResponseWriter.WriteHeader(status)
}

func (writer *idempotentResponseWriter) Write(body []byte) (int, error) {
	if writer.status == 0 {
		writer.WriteHeader(http.StatusOK)
	}
	if !writer.uncacheable {
		if writer.body.Len()+len(body) > _maxIdempotentResponseBytes {
			writer.uncacheable = true
			writer.body = bytes.Buffer{}
		} else {
			if _, err := writer.body.Write(body); err != nil {
				slog.Error("capture idempotent response body failed", "error", err)
			}
		}
	}
	return writer.ResponseWriter.Write(body)
}

func (writer *idempotentResponseWriter) Unwrap() http.ResponseWriter {
	return writer.ResponseWriter
}

func (writer *idempotentResponseWriter) Flush() {
	if flusher, ok := writer.ResponseWriter.(http.Flusher); ok {
		flusher.Flush()
	}
}

func replayIdempotentResponse(writer http.ResponseWriter, encoded []byte, fingerprint string) {
	response, err := decodeIdempotentResponse(encoded)
	if err != nil {
		slog.Debug("decode cached idempotency response failed", "error", err)
		writeIdempotencyConflict(writer, "idempotency_key_reused", "idempotency key was used with a different request")
		return
	}
	if response.Fingerprint != fingerprint {
		writeIdempotencyConflict(writer, "idempotency_key_reused", "idempotency key was used with a different request")
		return
	}
	for key, values := range response.Headers {
		writer.Header()[key] = append([]string(nil), values...)
	}
	writer.WriteHeader(response.Status)
	if len(response.Body) > 0 {
		if _, err := writer.Write(response.Body); err != nil {
			slog.Debug("replay idempotent response failed", "error", err)
		}
	}
}

func writeIdempotencyConflict(writer http.ResponseWriter, code, message string) {
	response.WriteProblem(writer, response.Problem{
		Status: http.StatusConflict,
		Code:   code,
		Detail: message,
	})
}

func authorizationScope(request *http.Request) string {
	if principal, ok := PrincipalFromRequest(request); ok {
		hash := sha256.Sum256([]byte(fmt.Sprintf("%s:%d", principal.Role, principal.UserID)))
		return hex.EncodeToString(hash[:])
	}
	hash := sha256.Sum256([]byte(strings.TrimSpace(request.Header.Get("Authorization"))))
	return hex.EncodeToString(hash[:])
}

func validIdempotencyKey(value string) bool {
	return len(value) >= 8 && len(value) <= 128 && !containsControlCharacter(value)
}

func requestFingerprint(request *http.Request, body []byte) string {
	authorization := authorizationScope(request)
	value := make([]byte, 0, len(request.Method)+len(request.URL.RequestURI())+len(body)+len(authorization)+3)
	value = append(value, request.Method...)
	value = append(value, '\n')
	value = append(value, request.URL.RequestURI()...)
	value = append(value, '\n')
	value = append(value, authorization...)
	value = append(value, '\n')
	value = append(value, stableRequestBody(request, body)...)
	hash := sha256.Sum256(value)
	return hex.EncodeToString(hash[:])
}

// Clients pick a new multipart boundary on every attempt, so a retry only matches without it.
func stableRequestBody(request *http.Request, body []byte) []byte {
	mediaType, parameters, err := mime.ParseMediaType(request.Header.Get("Content-Type"))
	boundary := parameters["boundary"]
	if err != nil || mediaType != "multipart/form-data" || boundary == "" {
		return body
	}
	return bytes.ReplaceAll(body, []byte("--"+boundary), []byte("--"))
}

func newLockToken() ([]byte, error) {
	token := make([]byte, 16)
	if _, err := rand.Read(token); err != nil {
		return nil, fmt.Errorf("generate idempotency lock token: %w", err)
	}
	return token, nil
}

func hashIdempotencyKey(key string) string {
	hash := sha256.Sum256([]byte(key))
	return hex.EncodeToString(hash[:8])
}

func cloneHeaders(headers http.Header) map[string][]string {
	clone := make(map[string][]string, len(headers))
	for key, values := range headers {
		if !isCacheableRepresentationHeader(key) {
			continue
		}
		clone[key] = append([]string(nil), values...)
	}
	return clone
}

func isCacheableRepresentationHeader(key string) bool {
	switch http.CanonicalHeaderKey(key) {
	case "Content-Type",
		"Content-Language",
		"Content-Disposition",
		"Content-Encoding",
		"Location",
		"Etag",
		"Last-Modified",
		"Cache-Control",
		"Deprecation",
		"Sunset",
		"Link":
		return true
	default:
		return false
	}
}
