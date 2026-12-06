package main

import (
	"context"
	"net/http"
	"net/http/httptest"
	"testing"
)

func TestProbeSucceedsOnlyWhenTheAPIIsReady(t *testing.T) {
	status := http.StatusOK
	server := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		if request.URL.Path != "/readyz" {
			t.Errorf("probed %s, want /readyz", request.URL.Path)
		}
		writer.WriteHeader(status)
	}))
	defer server.Close()

	if err := probe(context.Background(), server.URL+"/readyz"); err != nil {
		t.Fatalf("ready probe error = %v", err)
	}
	status = http.StatusServiceUnavailable
	if err := probe(context.Background(), server.URL+"/readyz"); err == nil {
		t.Fatal("probe accepted a not ready API")
	}
}

func TestReadinessURLUsesTheConfiguredPort(t *testing.T) {
	if got := readinessURL("9001"); got != "http://127.0.0.1:9001/readyz" {
		t.Fatalf("readinessURL() = %s", got)
	}
}
