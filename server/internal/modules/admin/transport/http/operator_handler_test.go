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

type operatorStoreStub struct {
	query    domain.ListQuery
	view     domain.AuditView
	recorded []domain.AuditRecord
}

func (stub *operatorStoreStub) Operators(context.Context, int) ([]domain.Operator, error) {
	seen := time.Date(2026, 12, 16, 1, 0, 0, 0, time.UTC)
	return []domain.Operator{
		{ID: 9, Name: "Ops Admin", Email: "ops@example.test", Standing: domain.AccountStanding{Status: "active"}, LastActiveAt: &seen, ActionCount: 4},
		{ID: 12, Name: "Second Admin", Email: "second@example.test", Standing: domain.AccountStanding{Status: "active"}},
	}, nil
}

func (stub *operatorStoreStub) AuditEvents(_ context.Context, view domain.AuditView, query domain.ListQuery, _ int) ([]domain.AuditEvent, error) {
	stub.view = view
	stub.query = query
	return []domain.AuditEvent{{
		ID: 3, ActorID: 9, ActorName: "Ops Admin", ActorRole: "admin",
		Action: "settlement.resolved", TargetType: "settlement", TargetID: "16", Outcome: "success",
		CreatedAt: time.Date(2026, 12, 16, 2, 0, 0, 0, time.UTC),
	}}, nil
}

func (stub *operatorStoreStub) RecordAuditEvent(_ context.Context, record domain.AuditRecord) error {
	stub.recorded = append(stub.recorded, record)
	return nil
}

type revokerStub struct{ subjects []string }

func (stub *revokerStub) RevokeSubject(_ context.Context, subject string) error {
	stub.subjects = append(stub.subjects, subject)
	return nil
}

func TestOperatorsAuditLogAndRename(t *testing.T) {
	operators := &operatorStoreStub{}
	users := &userStoreStub{suspended: map[int]string{}}
	revoker := &revokerStub{}
	accounts := accountReaderStub{9: {ID: 9, Name: "Ops", Email: "ops@example.test", Role: "admin", Status: "active"}}
	operatorService := adminapp.NewOperatorService(operators)
	router := chi.NewRouter()
	router.Use(middleware.RequestID)
	manager := security.NewTokenManager("admin-operator-handler-test-secret")
	NewRouter(RouterDependencies{
		Services: Services{
			Operators: operatorService,
			Users:     adminapp.NewUserService(users).WithAccessRevoker(revoker),
			Accounts:  adminapp.NewAccountService(accounts),
		},
		Verifier: manager,
		Audit:    NewAuditRecorder(operatorService),
	}).RegisterRoutes(router)
	token, err := manager.IssueWithRole("9", security.RoleAdmin)
	if err != nil {
		t.Fatal(err)
	}
	send := func(method, path, body string) *httptest.ResponseRecorder {
		request := httptest.NewRequest(method, path, strings.NewReader(body))
		request.Header.Set("Authorization", "Bearer "+token)
		request.Header.Set("Content-Type", "application/json")
		writer := httptest.NewRecorder()
		router.ServeHTTP(writer, request)
		return writer
	}

	list := send(http.MethodGet, "/api/v1/admin/operators", "")
	if list.Code != http.StatusOK || !strings.Contains(list.Body.String(), `"is_you":true`) ||
		!strings.Contains(list.Body.String(), `"action_count":4`) {
		t.Fatalf("operators = %d %s", list.Code, list.Body.String())
	}

	if self := send(http.MethodPost, "/api/v1/admin/operators/9/suspend", `{"reason":"Testing"}`); self.Code != http.StatusConflict {
		t.Fatalf("self suspend = %d %s", self.Code, self.Body.String())
	}
	if other := send(http.MethodPost, "/api/v1/admin/operators/12/suspend", `{"reason":"Left the team"}`); other.Code != http.StatusNoContent {
		t.Fatalf("suspend = %d %s", other.Code, other.Body.String())
	}
	if users.suspended[12] != "Left the team" || len(revoker.subjects) != 1 || revoker.subjects[0] != "12" {
		t.Fatalf("suspended = %+v, revoked = %+v", users.suspended, revoker.subjects)
	}
	if back := send(http.MethodPost, "/api/v1/admin/operators/12/reactivate", ""); back.Code != http.StatusNoContent {
		t.Fatalf("reactivate = %d", back.Code)
	}

	if blank := send(http.MethodPatch, "/api/v1/admin/me", `{"name":"   "}`); blank.Code != http.StatusUnprocessableEntity {
		t.Fatalf("blank rename = %d", blank.Code)
	}
	renamed := send(http.MethodPatch, "/api/v1/admin/me", `{"name":"  Ops   Lead "}`)
	if renamed.Code != http.StatusOK || !strings.Contains(renamed.Body.String(), `"name":"Ops Lead"`) {
		t.Fatalf("rename = %d %s", renamed.Code, renamed.Body.String())
	}

	if len(operators.recorded) != 3 {
		t.Fatalf("recorded = %+v", operators.recorded)
	}
	actions := []string{operators.recorded[0].Action, operators.recorded[1].Action, operators.recorded[2].Action}
	if strings.Join(actions, ",") != "operator.suspended,operator.reactivated,account.renamed" ||
		operators.recorded[0].TargetID != "12" || operators.recorded[0].ActorID != 9 {
		t.Fatalf("recorded = %+v", operators.recorded)
	}

	audit := send(http.MethodGet, "/api/v1/admin/audit-events?view=all", "")
	if audit.Code != http.StatusOK || operators.view != domain.AuditViewAll ||
		!strings.Contains(audit.Body.String(), `"action":"settlement.resolved"`) {
		t.Fatalf("audit = %d %s", audit.Code, audit.Body.String())
	}
	send(http.MethodGet, "/api/v1/admin/audit-events?view=bogus", "")
	if operators.view != domain.AuditViewAdmins {
		t.Fatalf("default view = %s", operators.view)
	}
}

func TestAuditEventsPassSearchAndView(t *testing.T) {
	stub := &operatorStoreStub{}
	handler := NewHandler(Services{Operators: adminapp.NewOperatorService(stub)})
	recorder := httptest.NewRecorder()
	handler.AuditEvents(recorder, httptest.NewRequest(http.MethodGet, "/audit-events?view=all&q=settlement", nil))
	if recorder.Code != http.StatusOK || stub.view != domain.AuditViewAll || stub.query.Search != "settlement" {
		t.Fatalf("status = %d, view = %s, query = %+v", recorder.Code, stub.view, stub.query)
	}
	if !strings.Contains(recorder.Body.String(), `"next_cursor":""`) {
		t.Fatalf("body = %s", recorder.Body.String())
	}
}
