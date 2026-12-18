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

func TestProbeDoesNotFollowRedirects(t *testing.T) {
	targetCalled := false
	target := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, _ *http.Request) {
		targetCalled = true
		writer.WriteHeader(http.StatusOK)
	}))
	defer target.Close()

	redirector := httptest.NewServer(http.HandlerFunc(func(writer http.ResponseWriter, request *http.Request) {
		http.Redirect(writer, request, target.URL+"/readyz", http.StatusFound)
	}))
	defer redirector.Close()

	if err := probe(t.Context(), redirector.URL+"/readyz"); err == nil {
		t.Fatal("probe accepted a redirect response")
	}
	if targetCalled {
		t.Fatal("probe followed redirect")
	}
}

func TestReadinessURLUsesTheConfiguredPort(t *testing.T) {
	if got := readinessURL("9001"); got != "http://127.0.0.1:9001/readyz" {
		t.Fatalf("readinessURL() = %s", got)
	}
}
