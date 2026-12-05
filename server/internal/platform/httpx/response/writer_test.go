package response

import (
	"compress/gzip"
	"encoding/json"
	"io"
	"net/http"
	"net/http/httptest"
	"slices"
	"strings"
	"testing"
)

func TestCompressibleJSON(t *testing.T) {
	for _, test := range []struct {
		name    string
		header  string
		length  int
		encoded bool
	}{
		{name: "negotiated", header: "br, GZip;q=0.5", length: 4096, encoded: true},
		{name: "wildcard", header: "*;q=0.4", length: 4096, encoded: true},
		{name: "explicit refusal", header: "*, gzip;q=0", length: 4096},
		{name: "prefer identity", header: "gzip;q=0.5, identity;q=1", length: 4096},
		{name: "unrecognized", header: "x-gzip-extension", length: 4096},
		{name: "unrequested", length: 4096},
		{name: "small", header: "gzip", length: 16},
	} {
		t.Run(test.name, func(t *testing.T) {
			payload := strings.Repeat("a", test.length)
			plain := httptest.NewRecorder()
			JSON(plain, http.StatusOK, payload)
			request := httptest.NewRequest(http.MethodGet, "/", nil)
			request.Header.Set("Accept-Encoding", test.header)
			recorder := httptest.NewRecorder()
			recorder.Header().Add("Vary", "Origin")
			CompressibleJSON(recorder, request, payload)
			if recorder.Code != http.StatusOK || recorder.Header().Get("Content-Type") != plain.Header().Get("Content-Type") {
				t.Fatalf("unexpected status or content type: %d, %v", recorder.Code, recorder.Header())
			}
			if test.length == 4096 && !slices.Equal(recorder.Header().Values("Vary"), []string{"Origin", "Accept-Encoding"}) {
				t.Fatalf("Vary = %v", recorder.Header().Values("Vary"))
			}
			encoding := recorder.Header().Get("Content-Encoding")
			if (encoding == "gzip") != test.encoded {
				t.Fatalf("Content-Encoding = %q, gzip expected: %t", encoding, test.encoded)
			}
			var body io.Reader = recorder.Body
			if test.encoded {
				if recorder.Body.Len() >= plain.Body.Len()/2 {
					t.Errorf("gzip body uses %d bytes vs %d plain", recorder.Body.Len(), plain.Body.Len())
				}
				reader, err := gzip.NewReader(body)
				if err != nil {
					t.Fatal(err)
				}
				defer reader.Close()
				body = reader
			}
			decoded, err := io.ReadAll(body)
			if err != nil || string(decoded) != plain.Body.String() {
				t.Fatalf("wire body changed the JSON representation: %v", err)
			}
		})
	}
}

func TestErrorUsesProblemContractAndKeepsLegacyMessageFields(t *testing.T) {
	writer := httptest.NewRecorder()

	Error(writer, http.StatusForbidden, "ride access denied")

	if writer.Code != http.StatusForbidden {
		t.Fatalf("status = %d, want %d", writer.Code, http.StatusForbidden)
	}
	if contentType := writer.Header().Get("Content-Type"); contentType != "application/problem+json" {
		t.Fatalf("content type = %q", contentType)
	}
	var problem Problem
	if err := json.Unmarshal(writer.Body.Bytes(), &problem); err != nil {
		t.Fatalf("decode problem: %v", err)
	}
	invalidStatus := problem.Status != http.StatusForbidden
	invalidCode := problem.Code != "forbidden"
	invalidError := problem.Error != "ride access denied"
	invalidMessage := problem.Message != "ride access denied"
	if invalidStatus || invalidCode || invalidError || invalidMessage {
		t.Fatalf("problem = %#v", problem)
	}
}

func TestJSONWritesJSONContentTypeBeforeStatus(t *testing.T) {
	writer := httptest.NewRecorder()

	JSON(writer, http.StatusOK, map[string]string{"status": "ok"})

	if writer.Code != http.StatusOK {
		t.Fatalf("status = %d, want %d", writer.Code, http.StatusOK)
	}
	if contentType := writer.Header().Get("Content-Type"); contentType != "application/json; charset=utf-8" {
		t.Fatalf("content type = %q", contentType)
	}
	var payload map[string]string
	if err := json.Unmarshal(writer.Body.Bytes(), &payload); err != nil {
		t.Fatalf("decode payload: %v", err)
	}
	if payload["status"] != "ok" {
		t.Fatalf("payload = %#v", payload)
	}
}

func TestJSONUsesSafeProblemWhenPayloadCannotBeEncoded(t *testing.T) {
	writer := httptest.NewRecorder()
	JSON(writer, http.StatusOK, struct{ Callback func() }{})

	if writer.Code != http.StatusInternalServerError {
		t.Fatalf("status = %d, want %d", writer.Code, http.StatusInternalServerError)
	}
	if contentType := writer.Header().Get("Content-Type"); contentType != "application/problem+json" {
		t.Fatalf("content type = %q", contentType)
	}
	if strings.Contains(writer.Body.String(), "unsupported type") {
		t.Fatalf("technical serialization detail leaked: %s", writer.Body.String())
	}
	var problem Problem
	if err := json.Unmarshal(writer.Body.Bytes(), &problem); err != nil {
		t.Fatalf("decode problem: %v", err)
	}
	if problem.Title != "Something went wrong on our end" || problem.Status != http.StatusInternalServerError {
		t.Fatalf("problem = %#v", problem)
	}
}
