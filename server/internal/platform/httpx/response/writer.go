package response

import (
	"bytes"
	"compress/gzip"
	"crypto/sha256"
	"encoding/json"
	"fmt"
	"io"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"sync"
	"time"
)

type Violation struct {
	Field  string `json:"field"`
	Reason string `json:"reason"`
}

type Problem struct {
	Type       string      `json:"type"`
	Title      string      `json:"title"`
	Status     int         `json:"status"`
	Code       string      `json:"code"`
	Detail     string      `json:"detail"`
	Error      string      `json:"error"`
	Message    string      `json:"message"`
	RequestID  string      `json:"request_id,omitempty"`
	Violations []Violation `json:"violations,omitempty"`
}

func JSON(writer http.ResponseWriter, status int, value any) {
	payload, ok := encodeJSON(writer, status, value)
	if !ok {
		return
	}
	writer.Header().Set("Content-Type", "application/json; charset=utf-8")
	writeJSON(writer, status, payload)
}

var gzipWriters = sync.Pool{New: func() any { return gzip.NewWriter(io.Discard) }}

func CompressibleJSON(writer http.ResponseWriter, request *http.Request, value any) {
	payload, ok := encodeJSON(writer, http.StatusOK, value)
	if !ok {
		return
	}
	writer.Header().Set("Content-Type", "application/json; charset=utf-8")
	if len(payload)+1 < 1024 {
		writeJSON(writer, http.StatusOK, payload)
		return
	}
	writer.Header().Add("Vary", "Accept-Encoding")
	if !acceptsGzip(request.Header.Values("Accept-Encoding")) {
		writeJSON(writer, http.StatusOK, payload)
		return
	}
	writer.Header().Set("Content-Encoding", "gzip")
	compressed := gzipWriters.Get().(*gzip.Writer)
	compressed.Reset(writer)
	_, writeErr := compressed.Write(append(payload, '\n'))
	closeErr := compressed.Close()
	compressed.Reset(io.Discard)
	gzipWriters.Put(compressed)
	if writeErr != nil || closeErr != nil {
		slog.DebugContext(request.Context(), "write gzip json response failed", "write_error", writeErr, "close_error", closeErr)
	}
}

func acceptsGzip(headers []string) bool {
	gzipQuality, wildcardQuality, identityQuality := -1.0, 0.0, 0.0
	for _, line := range headers {
		for entry := range strings.SplitSeq(line, ",") {
			coding, parameter, hasParameter := strings.Cut(entry, ";")
			quality := 1.0
			if hasParameter {
				name, value, ok := strings.Cut(parameter, "=")
				parsed, err := strconv.ParseFloat(strings.TrimSpace(value), 64)
				quality = 0
				if ok && strings.EqualFold(strings.TrimSpace(name), "q") && err == nil && parsed > 0 && parsed <= 1 {
					quality = parsed
				}
			}
			switch strings.ToLower(strings.TrimSpace(coding)) {
			case "gzip":
				gzipQuality = quality
			case "*":
				wildcardQuality = quality
			case "identity":
				identityQuality = quality
			}
		}
	}
	if gzipQuality < 0 {
		gzipQuality = wildcardQuality
	}
	return gzipQuality > 0 && gzipQuality >= identityQuality
}

func CachedJSON(writer http.ResponseWriter, request *http.Request, cacheControl string, value any) {
	payload, ok := encodeJSON(writer, http.StatusOK, value)
	if !ok {
		return
	}
	payload = append(payload, '\n')
	writer.Header().Set("Content-Type", "application/json; charset=utf-8")
	writer.Header().Set("Cache-Control", cacheControl)
	writer.Header().Set("ETag", fmt.Sprintf(`"%x"`, sha256.Sum256(payload)))
	http.ServeContent(writer, request, "", time.Time{}, bytes.NewReader(payload))
}

func encodeJSON(writer http.ResponseWriter, status int, value any) ([]byte, bool) {
	payload, err := json.Marshal(value)
	if err != nil {
		slog.Error("encode json response failed", "error", err, "status", status)
		WriteProblem(writer, Problem{
			Status:  http.StatusInternalServerError,
			Title:   "Something went wrong on our end",
			Detail:  "We encountered an unexpected issue while processing your request. Please try again in a few moments.",
			Message: "We encountered an unexpected issue while processing your request. Please try again in a few moments.",
		})
		return nil, false
	}
	return payload, true
}

func Error(writer http.ResponseWriter, status int, message string) {
	WriteProblem(writer, Problem{
		Type:    "about:blank",
		Title:   http.StatusText(status),
		Status:  status,
		Code:    ProblemCode(status),
		Detail:  message,
		Error:   message,
		Message: message,
	})
}

func WriteProblem(writer http.ResponseWriter, problem Problem) {
	if problem.Status == 0 {
		problem.Status = http.StatusInternalServerError
	}
	if problem.Status < 100 || problem.Status > 999 {
		problem.Status = http.StatusInternalServerError
	}
	if problem.Type == "" {
		problem.Type = "about:blank"
	}
	if problem.Title == "" {
		problem.Title = http.StatusText(problem.Status)
	}
	if problem.Code == "" {
		problem.Code = ProblemCode(problem.Status)
	}
	if problem.Detail == "" {
		problem.Detail = problem.Message
	}
	if problem.Message == "" {
		problem.Message = problem.Detail
	}
	if problem.Error == "" {
		problem.Error = problem.Detail
	}
	if problem.RequestID == "" {
		problem.RequestID = writer.Header().Get("X-Request-ID")
	}
	payload, err := json.Marshal(problem)
	if err != nil {
		slog.Error("encode problem response failed", "error", err, "status", problem.Status)
		return
	}
	writer.Header().Set("Content-Type", "application/problem+json")
	writeJSON(writer, problem.Status, payload)
}

func writeJSON(writer http.ResponseWriter, status int, payload []byte) {
	writer.WriteHeader(status)
	payload = append(payload, '\n')
	if _, err := writer.Write(payload); err != nil {
		slog.Debug("write json response failed", "error", err, "status", status)
	}
}

func ProblemCode(status int) string {
	switch status {
	case http.StatusBadRequest, http.StatusUnprocessableEntity:
		return "validation_error"
	case http.StatusUnauthorized:
		return "unauthorized"
	case http.StatusForbidden:
		return "forbidden"
	case http.StatusNotFound:
		return "not_found"
	case http.StatusMethodNotAllowed:
		return "method_not_allowed"
	case http.StatusConflict, http.StatusLocked:
		return "conflict"
	case http.StatusRequestEntityTooLarge:
		return "payload_too_large"
	case http.StatusTooManyRequests:
		return "rate_limited"
	case http.StatusServiceUnavailable:
		return "service_unavailable"
	case http.StatusInternalServerError:
		return "internal_error"
	default:
		return "request_failed"
	}
}
