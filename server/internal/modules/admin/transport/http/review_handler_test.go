package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

type reviewStoreStub struct {
	hidden  map[int]string
	adminID int
	query   domain.ListQuery
}

func (stub *reviewStoreStub) Reviews(_ context.Context, query domain.ListQuery, _ int) ([]domain.ManagedReview, error) {
	stub.query = query
	return []domain.ManagedReview{
		{Kind: domain.ReviewKindRider, ID: 5, Reference: "7016", AuthorName: "Althea", SubjectName: "Brandon", Rating: 1, Comment: "rude", Hidden: true, HiddenReason: "Abusive"},
		{Kind: domain.ReviewKindDriver, ID: 5, Rating: 5},
	}, nil
}

func (stub *reviewStoreStub) HideReviewComment(_ context.Context, reviewID, adminID int, reason string, _ time.Time) error {
	switch reviewID {
	case 404:
		return domain.ErrReviewNotFound
	case 7:
		return domain.ErrReviewHasNoComment
	}
	stub.hidden[reviewID] = reason
	stub.adminID = adminID
	return nil
}

func (stub *reviewStoreStub) RestoreReviewComment(_ context.Context, reviewID int) error {
	if _, ok := stub.hidden[reviewID]; !ok {
		return domain.ErrReviewNotHidden
	}
	delete(stub.hidden, reviewID)
	return nil
}

func TestReviewEndpoints(t *testing.T) {
	stub := &reviewStoreStub{hidden: map[int]string{}}
	handler := NewHandler(Services{Reviews: adminapp.NewReviewService(stub)})
	manager := security.NewTokenManager("admin-review-handler-test-secret")
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	router := chi.NewRouter()
	router.Use(middleware.RequireAuth(manager))
	router.Get("/reviews", handler.Reviews)
	router.Post("/reviews/{id}/hide", handler.HideReviewComment)
	router.Post("/reviews/{id}/restore", handler.RestoreReviewComment)
	send := func(method, path, body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(method, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		router.ServeHTTP(recorder, request)
		return recorder
	}

	list := send(http.MethodGet, "/reviews", "")
	if list.Code != http.StatusOK ||
		!strings.Contains(list.Body.String(), `"kind":"rider","id":5`) ||
		!strings.Contains(list.Body.String(), `"hidden":true,"hidden_reason":"Abusive"`) ||
		!strings.Contains(list.Body.String(), `"kind":"driver","id":5`) {
		t.Fatalf("list = %d %s", list.Code, list.Body.String())
	}
	for _, test := range []struct {
		path, body string
		status     int
	}{
		{"/reviews/5/hide", `{"reason":"  "}`, http.StatusUnprocessableEntity},
		{"/reviews/5/hide", `{"reason":"` + strings.Repeat("x", 501) + `"}`, http.StatusUnprocessableEntity},
		{"/reviews/404/hide", `{"reason":"Abusive"}`, http.StatusNotFound},
		{"/reviews/7/hide", `{"reason":"Abusive"}`, http.StatusConflict},
		{"/reviews/abc/hide", `{"reason":"Abusive"}`, http.StatusBadRequest},
		{"/reviews/5/hide", `{"reason":" Abusive language "}`, http.StatusNoContent},
		{"/reviews/5/restore", ``, http.StatusNoContent},
		{"/reviews/5/restore", ``, http.StatusConflict},
	} {
		if got := send(http.MethodPost, test.path, test.body).Code; got != test.status {
			t.Fatalf("%s %s = %d, want %d", test.path, test.body, got, test.status)
		}
	}
	if stub.adminID != 9 {
		t.Fatalf("hidden by = %d", stub.adminID)
	}
}

func TestReviewListCursorKeepsReviewKind(t *testing.T) {
	at := time.Date(2026, 12, 16, 3, 0, 0, 0, time.UTC)
	rows := make([]domain.ManagedReview, 0, adminapp.ReviewListLimit+1)
	for index := range adminapp.ReviewListLimit + 1 {
		rows = append(rows, domain.ManagedReview{Kind: domain.ReviewKindDriver, ID: 900 - index, CreatedAt: at})
	}
	page := domain.NewListPage(rows, adminapp.ReviewListLimit, func(review domain.ManagedReview) domain.ListCursor {
		return domain.ListCursor{At: review.CreatedAt, ID: int64(review.ID), Tag: string(review.Kind)}
	})
	cursor, err := domain.ParseListCursor(page.NextCursor)
	if err != nil || cursor.Tag != string(domain.ReviewKindDriver) || cursor.ID != int64(rows[adminapp.ReviewListLimit-1].ID) {
		t.Fatalf("cursor = %+v, %v", cursor, err)
	}

	stub := &reviewStoreStub{hidden: map[int]string{}}
	handler := NewHandler(Services{Reviews: adminapp.NewReviewService(stub)})
	recorder := httptest.NewRecorder()
	handler.Reviews(recorder, httptest.NewRequest(http.MethodGet, "/reviews?q=rude&cursor="+page.NextCursor, nil))
	if recorder.Code != http.StatusOK || stub.query.Search != "rude" || stub.query.After == nil || stub.query.After.Tag != "driver" {
		t.Fatalf("status = %d, query = %+v", recorder.Code, stub.query)
	}
}
