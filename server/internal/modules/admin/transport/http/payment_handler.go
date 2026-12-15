package http

import (
	"errors"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type settlementResponse struct {
	ID                 int           `json:"id"`
	RideID             int           `json:"ride_id"`
	Reference          string        `json:"reference"`
	RideStatus         string        `json:"ride_status"`
	GrossFare          int64         `json:"gross_fare"`
	CommissionBps      int           `json:"commission_bps"`
	CommissionAmount   int64         `json:"commission_amount"`
	DriverPayoutAmount int64         `json:"driver_payout_amount"`
	PaymentStatus      string        `json:"payment_status"`
	CashOutcome        string        `json:"cash_outcome"`
	CashReceived       int64         `json:"cash_received_amount"`
	CashChange         int64         `json:"cash_change_amount"`
	SettledAt          *time.Time    `json:"settled_at"`
	CreatedAt          string        `json:"created_at"`
	CompletedAt        *time.Time    `json:"completed_at"`
	Driver             partyResponse `json:"driver"`
	PlateNumber        string        `json:"plate_number"`
	Passenger          partyResponse `json:"passenger"`
	Pickup             string        `json:"pickup"`
	Dropoff            string        `json:"dropoff"`
	Resolution         string        `json:"resolution"`
	ResolutionNote     string        `json:"resolution_note"`
	ReviewedAt         *time.Time    `json:"reviewed_at"`
	ReviewerName       string        `json:"reviewer_name"`
}

type settlementResolutionRequest struct {
	Resolution string `json:"resolution"`
	Note       string `json:"note"`
}

func newSettlement(settlement domain.Settlement) settlementResponse {
	return settlementResponse{
		ID:                 settlement.ID,
		RideID:             settlement.RideID,
		Reference:          settlement.Reference,
		RideStatus:         settlement.RideStatus,
		GrossFare:          settlement.GrossFare,
		CommissionBps:      settlement.CommissionBps,
		CommissionAmount:   settlement.CommissionAmount,
		DriverPayoutAmount: settlement.DriverPayoutAmount,
		PaymentStatus:      settlement.PaymentStatus,
		CashOutcome:        settlement.CashOutcome,
		CashReceived:       settlement.CashReceived,
		CashChange:         settlement.CashChange,
		SettledAt:          settlement.SettledAt,
		CreatedAt:          settlement.CreatedAt.UTC().Format(time.RFC3339),
		CompletedAt:        settlement.CompletedAt,
		Driver:             *newParty(&settlement.Driver),
		PlateNumber:        settlement.PlateNumber,
		Passenger:          *newParty(&settlement.Passenger),
		Pickup:             settlement.Pickup,
		Dropoff:            settlement.Dropoff,
		Resolution:         settlement.Resolution,
		ResolutionNote:     settlement.ResolutionNote,
		ReviewedAt:         settlement.ReviewedAt,
		ReviewerName:       settlement.ReviewerName,
	}
}

func (handler *Handler) paymentsReady(w http.ResponseWriter) bool {
	if handler == nil || handler.payments == nil {
		response.Error(w, http.StatusInternalServerError, "Payments are temporarily unavailable.")
		return false
	}
	return true
}

func writePaymentError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrSettlementNotFound):
		response.Error(w, http.StatusNotFound, "This settlement was not found.")
	case errors.Is(err, domain.ErrSettlementNotResolvable):
		response.Error(w, http.StatusConflict, "Only completed trips with unconfirmed cash can be resolved.")
	case errors.Is(err, domain.ErrInvalidSettlementOutcome):
		response.Error(w, http.StatusUnprocessableEntity, "Choose reconciled or waived.")
	case errors.Is(err, domain.ErrReviewNoteRequired):
		response.Error(w, http.StatusUnprocessableEntity, "Add a note explaining the decision.")
	case errors.Is(err, domain.ErrReviewNoteTooLong):
		response.Error(w, http.StatusUnprocessableEntity, "The note is too long.")
	default:
		response.Error(w, http.StatusInternalServerError, "Payments are temporarily unavailable.")
	}
}

func (handler *Handler) Settlements(w http.ResponseWriter, r *http.Request) {
	if !handler.paymentsReady(w) {
		return
	}
	view, err := domain.ParseSettlementView(r.URL.Query().Get("view"))
	if err != nil {
		response.Error(w, http.StatusBadRequest, "view must be all or attention")
		return
	}
	settlements, hasMore, err := handler.payments.Settlements(r.Context(), view)
	if err != nil {
		writePaymentError(w, err)
		return
	}
	items := make([]settlementResponse, 0, len(settlements))
	for _, settlement := range settlements {
		items = append(items, newSettlement(settlement))
	}
	response.JSON(w, http.StatusOK, map[string]any{"view": view, "items": items, "has_more": hasMore})
}

func (handler *Handler) Settlement(w http.ResponseWriter, r *http.Request) {
	if !handler.paymentsReady(w) {
		return
	}
	settlementID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid settlement id")
		return
	}
	settlement, err := handler.payments.Settlement(r.Context(), settlementID)
	if err != nil {
		writePaymentError(w, err)
		return
	}
	response.JSON(w, http.StatusOK, newSettlement(settlement))
}

func (handler *Handler) ResolveSettlement(w http.ResponseWriter, r *http.Request) {
	if !handler.paymentsReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	settlementID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid settlement id")
		return
	}
	var payload settlementResolutionRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid resolution payload")
		return
	}
	if err := handler.payments.ResolveSettlement(r.Context(), settlementID, adminID, payload.Resolution, payload.Note); err != nil {
		writePaymentError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) WalletLedger(w http.ResponseWriter, r *http.Request) {
	if !handler.paymentsReady(w) {
		return
	}
	entries, hasMore, err := handler.payments.WalletLedger(r.Context())
	if err != nil {
		writePaymentError(w, err)
		return
	}
	items := make([]map[string]any, 0, len(entries))
	for _, entry := range entries {
		items = append(items, map[string]any{
			"id":                entry.ID,
			"driver_id":         entry.DriverID,
			"driver_name":       entry.DriverName,
			"ride_id":           entry.RideID,
			"reference":         entry.Reference,
			"amount":            entry.Amount,
			"commission_amount": entry.CommissionAmount,
			"kind":              entry.Kind,
			"created_at":        entry.CreatedAt.UTC().Format(time.RFC3339),
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) DriverEarnings(w http.ResponseWriter, r *http.Request) {
	if !handler.paymentsReady(w) {
		return
	}
	earnings, hasMore, err := handler.payments.DriverEarnings(r.Context())
	if err != nil {
		writePaymentError(w, err)
		return
	}
	items := make([]map[string]any, 0, len(earnings))
	for _, row := range earnings {
		items = append(items, map[string]any{
			"driver_id":          row.DriverID,
			"name":               row.Name,
			"phone":              row.Phone,
			"plate_number":       row.PlateNumber,
			"account_status":     row.AccountStatus,
			"balance":            row.Balance,
			"balance_updated_at": row.BalanceUpdatedAt,
			"completed_trips":    row.CompletedTrips,
			"paid_trips":         row.PaidTrips,
			"gross_paid":         row.GrossPaid,
			"commission_paid":    row.CommissionPaid,
			"payout_paid":        row.PayoutPaid,
			"unconfirmed_trips":  row.UnconfirmedTrips,
			"unconfirmed_amount": row.UnconfirmedAmount,
			"last_trip_at":       row.LastTripAt,
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}
