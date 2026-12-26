package http

import (
	"bytes"
	"context"
	"encoding/json"
	"mime/multipart"
	"net/http"
	"net/http/httptest"
	"net/textproto"
	"strings"
	"testing"
	"time"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/go-chi/chi/v5"
)

var testPNG = []byte("\x89PNG\r\n\x1a\n\x00\x00\x00\rIHDR")

type stubObjects struct{ stored int }

func (objects *stubObjects) Store(context.Context, []byte) (string, error) {
	objects.stored++
	return "proof-key", nil
}

func (objects *stubObjects) Read(context.Context, string, int64) ([]byte, error) {
	return testPNG, nil
}

func (objects *stubObjects) Delete(context.Context, string) error { return nil }

type stubTopUpStore struct {
	created  []creditapp.NewTopUp
	reviewed []domain.TopUpDecision
	listed   creditapp.AdminTopUpQuery
}

func (store *stubTopUpStore) PaymentDetails(context.Context) (domain.PaymentDetails, error) {
	return domain.PaymentDetails{BankName: "BDO", AccountName: "Drive Ops", AccountNumber: "0012", QRStorageKey: "qr", QRContentType: "image/png"}, nil
}

func (store *stubTopUpStore) SavePaymentDetails(context.Context, domain.PaymentDetailsInput, *creditapp.StoredImage, int, time.Time) (string, error) {
	return "", nil
}

func (store *stubTopUpStore) CreateTopUp(_ context.Context, topUp creditapp.NewTopUp) (domain.TopUp, error) {
	store.created = append(store.created, topUp)
	price := domain.PriceTopUp(topUp.Request.Amount)
	return domain.TopUp{
		ID:               5,
		Reference:        topUp.Reference,
		DriverID:         topUp.Request.DriverID,
		Amount:           topUp.Request.Amount,
		PriceAmount:      price.TotalAmount,
		CommissionAmount: price.CommissionAmount,
		PaymentMethod:    domain.PaymentMethodBankQR,
		PayerReference:   topUp.Request.PayerReference,
		Status:           domain.TopUpPending,
		CreatedAt:        time.Date(2026, 12, 16, 3, 0, 0, 0, time.UTC),
	}, nil
}

func (store *stubTopUpStore) DriverTopUps(context.Context, int, int64, int) ([]domain.TopUp, error) {
	return nil, nil
}

func (store *stubTopUpStore) AdminTopUps(_ context.Context, query creditapp.AdminTopUpQuery) ([]domain.TopUp, error) {
	store.listed = query
	return []domain.TopUp{{ID: 5, Reference: "TU-ABCD2345", DriverID: 41, Amount: 200, Status: domain.TopUpPending}}, nil
}

func (store *stubTopUpStore) AdminTopUp(context.Context, int64) (domain.TopUp, error) {
	return domain.TopUp{ID: 5, Reference: "TU-ABCD2345", Status: domain.TopUpRejected}, nil
}

func (store *stubTopUpStore) ReviewTopUp(_ context.Context, _ int64, _ int, decision domain.TopUpDecision, _ time.Time) error {
	store.reviewed = append(store.reviewed, decision)
	return nil
}

func newTopUpMux(t *testing.T, store *stubTopUpStore) (*chi.Mux, *security.TokenManager) {
	t.Helper()
	verifier := security.NewTokenManager("test-secret")
	topUps := creditapp.NewTopUpService(store, &stubObjects{}, http.DetectContentType,
		creditapp.WithReferenceGenerator(func() (string, error) { return "TU-ABCD2345", nil }))
	mux := chi.NewRouter()
	NewRouter(Dependencies{
		Service:    creditapp.NewService(&stubStore{}),
		TopUps:     topUps,
		Verifier:   verifier,
		Authorizer: security.NewAdminAuthorizer(""),
	}).RegisterRoutes(mux)
	return mux, verifier
}

func signed(t *testing.T, verifier *security.TokenManager, request *http.Request, role string) *http.Request {
	t.Helper()
	token, err := verifier.IssueWithRole("41", role)
	if err != nil {
		t.Fatal(err)
	}
	request.Header.Set("Authorization", "Bearer "+token)
	return request
}

func topUpForm(t *testing.T, fields map[string]string, proof []byte) (*bytes.Buffer, string) {
	t.Helper()
	body := &bytes.Buffer{}
	writer := multipart.NewWriter(body)
	for name, value := range fields {
		if err := writer.WriteField(name, value); err != nil {
			t.Fatal(err)
		}
	}
	if proof != nil {
		header := textproto.MIMEHeader{}
		header.Set("Content-Disposition", `form-data; name="proof"; filename="proof.png"`)
		header.Set("Content-Type", "image/png")
		part, err := writer.CreatePart(header)
		if err != nil {
			t.Fatal(err)
		}
		if _, err := part.Write(proof); err != nil {
			t.Fatal(err)
		}
	}
	if err := writer.Close(); err != nil {
		t.Fatal(err)
	}
	return body, writer.FormDataContentType()
}

func postTopUp(t *testing.T, mux *chi.Mux, verifier *security.TokenManager, fields map[string]string, proof []byte) *httptest.ResponseRecorder {
	t.Helper()
	body, contentType := topUpForm(t, fields, proof)
	request := httptest.NewRequest(http.MethodPost, "/api/v1/drivers/me/credits/top-ups", body)
	request.Header.Set("Content-Type", contentType)
	recorder := httptest.NewRecorder()
	mux.ServeHTTP(recorder, signed(t, verifier, request, security.RoleDriver))
	return recorder
}

func TestDriverRequestsATopUpWithProof(t *testing.T) {
	t.Parallel()

	store := &stubTopUpStore{}
	mux, verifier := newTopUpMux(t, store)

	recorder := postTopUp(t, mux, verifier, map[string]string{"amount": "200", "payer_reference": "BDO-778"}, testPNG)
	if recorder.Code != http.StatusCreated {
		t.Fatalf("status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	var topUp TopUpResponse
	if err := json.Unmarshal(recorder.Body.Bytes(), &topUp); err != nil {
		t.Fatal(err)
	}
	if topUp.Reference != "TU-ABCD2345" || topUp.Amount != 200 || topUp.Status != "pending" || topUp.PaymentMethod != "bank_qr" {
		t.Fatalf("top-up = %+v", topUp)
	}
	if topUp.PriceAmount != 16_800 || topUp.CommissionAmount != 2_800 {
		t.Fatalf("price = (%d, %d), want (16800, 2800)", topUp.PriceAmount, topUp.CommissionAmount)
	}
	if len(store.created) != 1 || store.created[0].Request.DriverID != 41 || store.created[0].Request.PayerReference != "BDO-778" {
		t.Fatalf("created = %+v", store.created)
	}
}

func TestPaymentDetailsTellTheDriverTheCreditPrice(t *testing.T) {
	t.Parallel()

	details := NewPaymentDetailsResponse(domain.PaymentDetails{BankName: "BDO"})
	if details.CreditBasePriceAmount != 70 || details.CommissionBPS != 2_000 {
		t.Fatalf("price = (%d, %d), want (70, 2000)", details.CreditBasePriceAmount, details.CommissionBPS)
	}
}

func TestRepeatedTopUpWithTheSameKeyIsSentOnce(t *testing.T) {
	t.Parallel()

	store := &stubTopUpStore{}
	verifier := security.NewTokenManager("test-secret")
	mux := chi.NewRouter()
	NewRouter(Dependencies{
		Service:  creditapp.NewService(&stubStore{}),
		TopUps:   creditapp.NewTopUpService(store, &stubObjects{}, http.DetectContentType),
		Verifier: verifier,
		RouteSecurity: middleware.NewRouteSecurity(middleware.RouteSecurityDependencies{
			Idempotency: middleware.NewIdempotency(middleware.IdempotencyDependencies{Store: middleware.NewMemoryIdempotencyStore()}),
		}),
	}).RegisterRoutes(mux)
	send := func(amount string) *httptest.ResponseRecorder {
		body, contentType := topUpForm(t, map[string]string{"amount": amount}, testPNG)
		request := httptest.NewRequest(http.MethodPost, "/api/v1/drivers/me/credits/top-ups", body)
		request.Header.Set("Content-Type", contentType)
		request.Header.Set("Idempotency-Key", "top-up-draft-1")
		recorder := httptest.NewRecorder()
		mux.ServeHTTP(recorder, signed(t, verifier, request, security.RoleDriver))
		return recorder
	}

	first, retry := send("200"), send("200")
	if first.Code != http.StatusCreated || retry.Code != http.StatusCreated {
		t.Fatalf("first = %d, retry = %d; body = %s", first.Code, retry.Code, retry.Body.String())
	}
	if len(store.created) != 1 || first.Body.String() != retry.Body.String() {
		t.Fatalf("created = %d, first = %s, retry = %s", len(store.created), first.Body.String(), retry.Body.String())
	}
	if changed := send("300"); changed.Code != http.StatusConflict || len(store.created) != 1 {
		t.Fatalf("changed = %d, created = %d", changed.Code, len(store.created))
	}
}

func TestDriverTopUpRefusals(t *testing.T) {
	t.Parallel()

	for _, testCase := range []struct {
		name   string
		fields map[string]string
		proof  []byte
		want   int
	}{
		{name: "missing proof", fields: map[string]string{"amount": "200"}, want: http.StatusUnprocessableEntity},
		{name: "amount too small", fields: map[string]string{"amount": "10"}, proof: testPNG, want: http.StatusUnprocessableEntity},
		{name: "amount not a number", fields: map[string]string{"amount": "lots"}, proof: testPNG, want: http.StatusUnprocessableEntity},
		{name: "unknown field", fields: map[string]string{"amount": "200", "status": "approved"}, proof: testPNG, want: http.StatusBadRequest},
		{name: "not an image", fields: map[string]string{"amount": "200"}, proof: []byte("plain text"), want: http.StatusUnsupportedMediaType},
	} {
		t.Run(testCase.name, func(t *testing.T) {
			t.Parallel()
			store := &stubTopUpStore{}
			mux, verifier := newTopUpMux(t, store)
			recorder := postTopUp(t, mux, verifier, testCase.fields, testCase.proof)
			if recorder.Code != testCase.want {
				t.Fatalf("status = %d, want %d; body = %s", recorder.Code, testCase.want, recorder.Body.String())
			}
			if len(store.created) != 0 {
				t.Fatalf("created %d top-ups", len(store.created))
			}
		})
	}
}

func TestTopUpReviewIsAdminOnly(t *testing.T) {
	t.Parallel()

	store := &stubTopUpStore{}
	mux, verifier := newTopUpMux(t, store)
	for _, role := range []string{security.RoleDriver, security.RolePassenger} {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(http.MethodPost, "/api/v1/admin/credits/top-ups/5/approve", nil)
		mux.ServeHTTP(recorder, signed(t, verifier, request, role))
		if recorder.Code != http.StatusForbidden {
			t.Fatalf("%s approve status = %d", role, recorder.Code)
		}
	}
	if len(store.reviewed) != 0 {
		t.Fatalf("reviewed = %+v", store.reviewed)
	}

	recorder := httptest.NewRecorder()
	request := httptest.NewRequest(http.MethodGet, "/api/v1/admin/credits/top-ups?status=all&q=TU-ABCD", nil)
	mux.ServeHTTP(recorder, signed(t, verifier, request, security.RoleAdmin))
	if recorder.Code != http.StatusOK {
		t.Fatalf("admin list status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	if store.listed.Status != domain.TopUpAll || store.listed.Search != "TU-ABCD" {
		t.Fatalf("listed = %+v", store.listed)
	}
}

func TestRejectingATopUpNeedsAReason(t *testing.T) {
	t.Parallel()

	store := &stubTopUpStore{}
	mux, verifier := newTopUpMux(t, store)
	reject := func(body string) *httptest.ResponseRecorder {
		recorder := httptest.NewRecorder()
		request := httptest.NewRequest(http.MethodPost, "/api/v1/admin/credits/top-ups/5/reject", strings.NewReader(body))
		mux.ServeHTTP(recorder, signed(t, verifier, request, security.RoleAdmin))
		return recorder
	}

	if recorder := reject(`{"reason":"  "}`); recorder.Code != http.StatusUnprocessableEntity {
		t.Fatalf("blank reason status = %d", recorder.Code)
	}
	if recorder := reject(`{"reason":"x","credits":500}`); recorder.Code != http.StatusBadRequest {
		t.Fatalf("unknown field status = %d", recorder.Code)
	}
	recorder := reject(`{"reason":"Amount does not match the screenshot"}`)
	if recorder.Code != http.StatusOK {
		t.Fatalf("reject status = %d; body = %s", recorder.Code, recorder.Body.String())
	}
	if len(store.reviewed) != 1 || store.reviewed[0].Status != domain.TopUpRejected {
		t.Fatalf("reviewed = %+v", store.reviewed)
	}
}

func TestDriverCanReadThePaymentQRCode(t *testing.T) {
	t.Parallel()

	mux, verifier := newTopUpMux(t, &stubTopUpStore{})
	recorder := httptest.NewRecorder()
	request := httptest.NewRequest(http.MethodGet, "/api/v1/drivers/me/credits/payment-details/qr", nil)
	mux.ServeHTTP(recorder, signed(t, verifier, request, security.RoleDriver))
	if recorder.Code != http.StatusOK || recorder.Header().Get("Content-Type") != "image/png" {
		t.Fatalf("status = %d type = %q", recorder.Code, recorder.Header().Get("Content-Type"))
	}
	if recorder.Header().Get("Cache-Control") != "private, no-store" {
		t.Fatalf("cache control = %q", recorder.Header().Get("Cache-Control"))
	}
	if !bytes.Equal(recorder.Body.Bytes(), testPNG) {
		t.Fatal("body does not match the stored image")
	}
}
