package middleware

import (
	"bufio"
	"io"
	"log/slog"
	"net"
	"net/http"
	"time"
)

func Logging(logger *slog.Logger) func(http.Handler) http.Handler {
	if logger == nil {
		logger = slog.Default()
	}
	return func(next http.Handler) http.Handler {
		return http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
			startedAt := time.Now()
			response := &statusWriter{ResponseWriter: writer}
			next.ServeHTTP(response, request)
			status := response.statusCode()
			requestID := RequestIDFromRequest(request)
			if requestID == "" {
				requestID = response.Header().Get("X-Request-ID")
			}
			logger.InfoContext(request.Context(),
				"http request",
				"request_id", requestID,
				"method", request.Method,
				"path", request.URL.Path,
				"status", status,
				"request_bytes", request.ContentLength,
				"response_bytes", response.responseBytes(),
				"cancelled", request.Context().Err() != nil,
				"client_ip", ClientIPFromRequest(request),
				"user_agent", request.UserAgent(),
				"duration_ms", time.Since(startedAt).Milliseconds(),
			)
			isSecurityStatus := status == http.StatusUnauthorized ||
				status == http.StatusForbidden || status == http.StatusTooManyRequests
			if isSecurityStatus {
				logger.WarnContext(request.Context(),
					"security event",
					"event", securityEvent(status),
					"request_id", requestID,
					"method", request.Method,
					"path", request.URL.Path,
					"client_ip", ClientIPFromRequest(request),
					"user_agent", request.UserAgent(),
				)
			}
		})
	}
}

type statusWriter struct {
	http.ResponseWriter
	status       int
	bytesWritten int64
	hijacked     bool
}

var _ http.ResponseWriter = (*statusWriter)(nil)

func (writer *statusWriter) WriteHeader(status int) {
	if writer.status != 0 {
		return
	}
	writer.status = status
	writer.ResponseWriter.WriteHeader(status)
}

func (writer *statusWriter) Write(body []byte) (int, error) {
	if writer.status == 0 {
		writer.WriteHeader(http.StatusOK)
	}
	written, err := writer.ResponseWriter.Write(body)
	writer.bytesWritten += int64(written)
	return written, err
}

func (writer *statusWriter) Flush() {
	if writer.status == 0 {
		writer.WriteHeader(http.StatusOK)
	}
	if flusher, ok := writer.ResponseWriter.(http.Flusher); ok {
		flusher.Flush()
	}
}

func (writer *statusWriter) Hijack() (net.Conn, *bufio.ReadWriter, error) {
	connection, buffered, err := http.NewResponseController(writer.ResponseWriter).Hijack()
	if err == nil {
		writer.hijacked = true
		// The upgrade response is written to the taken-over connection, so
		// record it here rather than logging the default 200 when it closes.
		if writer.status == 0 {
			writer.status = http.StatusSwitchingProtocols
		}
	}
	return connection, buffered, err
}

func (writer *statusWriter) ReadFrom(reader io.Reader) (int64, error) {
	if writer.status == 0 {
		writer.WriteHeader(http.StatusOK)
	}
	if readerFrom, ok := writer.ResponseWriter.(io.ReaderFrom); ok {
		read, err := readerFrom.ReadFrom(reader)
		writer.bytesWritten += read
		return read, err
	}
	read, err := io.Copy(writer.ResponseWriter, reader)
	writer.bytesWritten += read
	return read, err
}

func (writer *statusWriter) Push(target string, options *http.PushOptions) error {
	if pusher, ok := writer.ResponseWriter.(http.Pusher); ok {
		return pusher.Push(target, options)
	}
	return http.ErrNotSupported
}

func (writer *statusWriter) Unwrap() http.ResponseWriter {
	return writer.ResponseWriter
}

func (writer *statusWriter) statusCode() int {
	if writer.status == 0 {
		return http.StatusOK
	}
	return writer.status
}

func (writer *statusWriter) responseBytes() int64 {
	if writer.hijacked {
		return -1
	}
	return writer.bytesWritten
}

func securityEvent(status int) string {
	switch status {
	case http.StatusUnauthorized:
		return "authentication_failed"
	case http.StatusForbidden:
		return "request_forbidden"
	case http.StatusTooManyRequests:
		return "rate_limit_exceeded"
	default:
		return "request_rejected"
	}
}
