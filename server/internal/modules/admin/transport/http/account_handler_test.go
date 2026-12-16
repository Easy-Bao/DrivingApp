package http

import (
	"context"
	"net/http"
	"net/http/httptest"
	"strings"
	"testing"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type accountReaderStub map[int]domain.Account

func (reader accountReaderStub) Account(_ context.Context, id int) (domain.Account, error) {
	account, ok := reader[id]
	if !ok {
		return domain.Account{}, domain.ErrAccountNotFound
	}
	return account, nil
}

func (reader accountReaderStub) UpdateAccountName(_ context.Context, id int, name string) error {
	account, ok := reader[id]
	if !ok || account.Status != "active" {
		return domain.ErrAccountNotFound
	}
	account.Name = name
	reader[id] = account
	return nil
}

func TestMeReturnsTheSignedInAdmin(t *testing.T) {
	manager := security.NewTokenManager("admin-me-handler-test-secret")
	handler := NewHandler(Services{Accounts: adminapp.NewAccountService(accountReaderStub{
		5: {ID: 5, Name: "Ops", Email: "ops@example.test", Role: "admin", Status: "active"},
		6: {ID: 6, Name: "Gone", Email: "gone@example.test", Role: "admin", Status: "suspended"},
	})})
	protected := middleware.RequireAuth(manager)(http.HandlerFunc(handler.Me))

	for _, test := range []struct {
		subject string
		status  int
		body    string
	}{
		{subject: "5", status: http.StatusOK, body: `{"id":5,"name":"Ops","email":"ops@example.test","phone":"","role":"admin","joined_at":""}`},
		{subject: "6", status: http.StatusForbidden},
		{subject: "7", status: http.StatusUnauthorized},
	} {
		token, err := manager.IssueWithRole(test.subject, security.RoleAdmin)
		if err != nil {
			t.Fatal(err)
		}
		request := httptest.NewRequest(http.MethodGet, "/api/v1/admin/me", nil)
		request.Header.Set("Authorization", "Bearer "+token)
		writer := httptest.NewRecorder()
		protected.ServeHTTP(writer, request)
		if writer.Code != test.status {
			t.Fatalf("subject %s: status = %d, want %d", test.subject, writer.Code, test.status)
		}
		if test.body != "" && strings.TrimSpace(writer.Body.String()) != test.body {
			t.Fatalf("subject %s: body = %s", test.subject, writer.Body.String())
		}
	}
}
