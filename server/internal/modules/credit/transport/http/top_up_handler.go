package http

import (
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	creditapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/credit/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

const (
	_maxReviewPayloadBytes int64 = 2 << 10
	_maxAdminSearchLength        = 100
)

type TopUpHandler struct {
	service *creditapp.TopUpService
}

func NewTopUpHandler(service *creditapp.TopUpService) *TopUpHandler {
	return &TopUpHandler{service: service}
}

type PaymentDetailsResponse struct {
	BankName              string    `json:"bank_name"`
	AccountName           string    `json:"account_name"`
	AccountNumber         string    `json:"account_number"`
	UpdatedAt             time.Time `json:"updated_at"`
	CreditBasePriceAmount int64     `json:"credit_base_price_amount"`
	CommissionBPS         int64     `json:"commission_bps"`
}

type AdminPaymentDetailsResponse struct {
	PaymentDetailsResponse
	UpdatedByName string `json:"updated_by_name"`
}

type TopUpResponse struct {
	ID               int64      `json:"id"`
	Reference        string     `json:"reference"`
	Amount           int64      `json:"amount"`
	PriceAmount      int64      `json:"price_amount"`
	CommissionAmount int64      `json:"commission_amount"`
	PaymentMethod    string     `json:"payment_method"`
	PayerReference   string     `json:"payer_reference"`
	Status           string     `json:"status"`
	RejectionReason  string     `json:"rejection_reason"`
	ReviewedAt       *time.Time `json:"reviewed_at"`
	CreatedAt        time.Time  `json:"created_at"`
}

type TopUpDriverResponse struct {
	ID      int    `json:"id"`
	Name    string `json:"name"`
	Phone   string `json:"phone"`
	Balance int64  `json:"balance"`
}

type AdminTopUpResponse struct {
	TopUpResponse
	Driver       TopUpDriverResponse `json:"driver"`
	ReviewerName string              `json:"reviewer_name"`
}

type TopUpPageResponse struct {
	Items      []TopUpResponse `json:"items"`
	NextBefore *int64          `json:"next_before"`
}

type AdminTopUpPageResponse struct {
	Items      []AdminTopUpResponse `json:"items"`
	HasMore    bool                 `json:"has_more"`
	NextCursor string               `json:"next_cursor"`
}

type rejectTopUpRequest struct {
	Reason string `json:"reason"`
}

func NewPaymentDetailsResponse(details domain.PaymentDetails) PaymentDetailsResponse {
	return PaymentDetailsResponse{
		BankName:              details.BankName,
		AccountName:           details.AccountName,
		AccountNumber:         details.AccountNumber,
		UpdatedAt:             details.UpdatedAt.UTC(),
		CreditBasePriceAmount: domain.CreditBasePriceAmount,
		CommissionBPS:         domain.TopUpCommissionBPS,
	}
}

func NewTopUpResponse(topUp domain.TopUp) TopUpResponse {
	var reviewedAt *time.Time
	if topUp.ReviewedAt != nil {
		value := topUp.ReviewedAt.UTC()
		reviewedAt = &value
	}
	return TopUpResponse{
		ID:               topUp.ID,
		Reference:        topUp.Reference,
		Amount:           topUp.Amount,
		PriceAmount:      topUp.PriceAmount,
		CommissionAmount: topUp.CommissionAmount,
		PaymentMethod:    string(topUp.PaymentMethod),
		PayerReference:   topUp.PayerReference,
		Status:           string(topUp.Status),
		RejectionReason:  topUp.RejectionReason,
		ReviewedAt:       reviewedAt,
		CreatedAt:        topUp.CreatedAt.UTC(),
	}
}

func NewAdminTopUpResponse(topUp domain.TopUp) AdminTopUpResponse {
	return AdminTopUpResponse{
		TopUpResponse: NewTopUpResponse(topUp),
		Driver: TopUpDriverResponse{
			ID:      topUp.DriverID,
			Name:    topUp.DriverName,
			Phone:   topUp.DriverPhone,
			Balance: topUp.DriverBalance,
		},
		ReviewerName: topUp.ReviewerName,
	}
}

func (handler *TopUpHandler) ready(writer http.ResponseWriter) bool {
	if handler != nil && handler.service != nil {
		return true
	}
	writeTopUpError(writer, creditapp.ErrServiceUnavailable)
	return false
}

func (handler *TopUpHandler) PaymentDetails(writer http.ResponseWriter, request *http.Request) {
	if !handler.ready(writer) {
		return
	}
	details, err := handler.service.PaymentDetails(request.Context())
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewPaymentDetailsResponse(details))
}

func (handler *TopUpHandler) AdminPaymentDetails(writer http.ResponseWriter, request *http.Request) {
	if !handler.ready(writer) {
		return
	}
	details, err := handler.service.PaymentDetails(request.Context())
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, AdminPaymentDetailsResponse{
		PaymentDetailsResponse: NewPaymentDetailsResponse(details),
		UpdatedByName:          details.UpdatedByName,
	})
}

func (handler *TopUpHandler) PaymentQRCode(writer http.ResponseWriter, request *http.Request) {
	if !handler.ready(writer) {
		return
	}
	image, err := handler.service.PaymentQRCode(request.Context())
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	writeImage(writer, request, image, "payment-qr")
}

func (handler *TopUpHandler) SavePaymentDetails(writer http.ResponseWriter, request *http.Request) {
	adminID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ready(writer) {
		return
	}
	form, err := readUploadForm(
		request,
		"qr_code",
		[]string{"bank_name", "account_name", "account_number"},
		handler.service.MaxImageBytes(),
	)
	if err != nil {
		writeUploadError(writer, err)
		return
	}
	input, err := domain.NewPaymentDetailsInput(
		form.fields["bank_name"],
		form.fields["account_name"],
		form.fields["account_number"],
	)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	if form.filePresent && len(form.file) == 0 {
		response.Error(writer, http.StatusUnprocessableEntity, "Choose a JPEG or PNG image for the QR code.")
		return
	}
	details, err := handler.service.SavePaymentDetails(request.Context(), adminID, input, form.contentType, form.file)
	if err != nil {
		if errors.Is(err, domain.ErrInvalidImage) {
			response.Error(writer, http.StatusUnprocessableEntity, "Choose a JPEG or PNG image for the QR code.")
			return
		}
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, AdminPaymentDetailsResponse{
		PaymentDetailsResponse: NewPaymentDetailsResponse(details),
		UpdatedByName:          details.UpdatedByName,
	})
}

func (handler *TopUpHandler) RequestTopUp(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ready(writer) {
		return
	}
	form, err := readUploadForm(
		request,
		"proof",
		[]string{"amount", "payer_reference"},
		handler.service.MaxImageBytes(),
	)
	if err != nil {
		writeUploadError(writer, err)
		return
	}
	amount, err := strconv.ParseInt(strings.TrimSpace(form.fields["amount"]), 10, 64)
	if err != nil {
		writeTopUpError(writer, domain.ErrInvalidTopUpAmount)
		return
	}
	topUpRequest, err := domain.NewTopUpRequest(driverID, amount, form.fields["payer_reference"])
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	if len(form.file) == 0 {
		writeTopUpError(writer, domain.ErrInvalidImage)
		return
	}
	topUp, err := handler.service.RequestTopUp(request.Context(), topUpRequest, form.contentType, form.file)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusCreated, NewTopUpResponse(topUp))
}

func (handler *TopUpHandler) DriverTopUps(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	if !handler.ready(writer) {
		return
	}
	query := request.URL.Query()
	beforeID, okBefore := optionalPositiveInt64(query.Get("before"))
	limit, okLimit := optionalPositiveInt64(query.Get("limit"))
	if !okBefore || !okLimit {
		response.Error(writer, http.StatusBadRequest, "The page request is invalid.")
		return
	}
	page, err := handler.service.DriverTopUps(
		request.Context(),
		driverID,
		beforeID,
		int(min(limit, creditapp.MaxTopUpPageSize)),
	)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	items := make([]TopUpResponse, 0, len(page.TopUps))
	for _, topUp := range page.TopUps {
		items = append(items, NewTopUpResponse(topUp))
	}
	result := TopUpPageResponse{Items: items}
	if page.NextBeforeID > 0 {
		next := page.NextBeforeID
		result.NextBefore = &next
	}
	response.JSON(writer, http.StatusOK, result)
}

func (handler *TopUpHandler) AdminTopUps(writer http.ResponseWriter, request *http.Request) {
	if !handler.ready(writer) {
		return
	}
	query := request.URL.Query()
	status, err := domain.ParseTopUpStatusFilter(query.Get("status"))
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "status must be pending, approved, rejected or all")
		return
	}
	search := strings.Join(strings.Fields(query.Get("q")), " ")
	if utf8.RuneCountInString(search) > _maxAdminSearchLength {
		response.Error(writer, http.StatusBadRequest, "Search is too long. Use 100 characters or fewer.")
		return
	}
	beforeID, ok := optionalPositiveInt64(query.Get("cursor"))
	if !ok {
		response.Error(writer, http.StatusBadRequest, "This list link is no longer valid. Reload the page.")
		return
	}
	page, err := handler.service.AdminTopUps(request.Context(), status, search, beforeID)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	items := make([]AdminTopUpResponse, 0, len(page.TopUps))
	for _, topUp := range page.TopUps {
		items = append(items, NewAdminTopUpResponse(topUp))
	}
	result := AdminTopUpPageResponse{Items: items}
	if page.NextBeforeID > 0 {
		result.HasMore = true
		result.NextCursor = strconv.FormatInt(page.NextBeforeID, 10)
	}
	response.JSON(writer, http.StatusOK, result)
}

func (handler *TopUpHandler) AdminTopUp(writer http.ResponseWriter, request *http.Request) {
	id, ok := topUpID(writer, request)
	if !ok || !handler.ready(writer) {
		return
	}
	topUp, err := handler.service.AdminTopUp(request.Context(), id)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewAdminTopUpResponse(topUp))
}

func (handler *TopUpHandler) Proof(writer http.ResponseWriter, request *http.Request) {
	id, ok := topUpID(writer, request)
	if !ok || !handler.ready(writer) {
		return
	}
	image, err := handler.service.Proof(request.Context(), id)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	writeImage(writer, request, image, "top-up-proof")
}

func (handler *TopUpHandler) Approve(writer http.ResponseWriter, request *http.Request) {
	handler.review(writer, request, func() (domain.TopUpDecision, error) {
		return domain.ApproveTopUp(), nil
	})
}

func (handler *TopUpHandler) Reject(writer http.ResponseWriter, request *http.Request) {
	handler.review(writer, request, func() (domain.TopUpDecision, error) {
		var payload rejectTopUpRequest
		decoder := json.NewDecoder(http.MaxBytesReader(writer, request.Body, _maxReviewPayloadBytes))
		decoder.DisallowUnknownFields()
		if err := decoder.Decode(&payload); err != nil {
			return domain.TopUpDecision{}, errInvalidReviewPayload
		}
		return domain.RejectTopUp(payload.Reason)
	})
}

var errInvalidReviewPayload = errors.New("invalid review payload")

func (handler *TopUpHandler) review(
	writer http.ResponseWriter,
	request *http.Request,
	decide func() (domain.TopUpDecision, error),
) {
	adminID, ok := middleware.PrincipalUserID(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	id, ok := topUpID(writer, request)
	if !ok || !handler.ready(writer) {
		return
	}
	decision, err := decide()
	if errors.Is(err, errInvalidReviewPayload) {
		response.Error(writer, http.StatusBadRequest, "The review request is invalid.")
		return
	}
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	topUp, err := handler.service.Review(request.Context(), id, adminID, decision)
	if err != nil {
		writeTopUpError(writer, err)
		return
	}
	response.JSON(writer, http.StatusOK, NewAdminTopUpResponse(topUp))
}

func topUpID(writer http.ResponseWriter, request *http.Request) (int64, bool) {
	return sharedrequest.PositiveInt64Param(writer, request, "id", "invalid top-up id")
}

func writeImage(writer http.ResponseWriter, request *http.Request, image creditapp.Image, name string) {
	extension := ".png"
	if image.ContentType == "image/jpeg" {
		extension = ".jpg"
	}
	writer.Header().Set("Cache-Control", "private, no-store")
	writer.Header().Set("Content-Disposition", `inline; filename="`+name+extension+`"`)
	writer.Header().Set("Content-Length", strconv.Itoa(len(image.Bytes)))
	writer.Header().Set("Content-Type", image.ContentType)
	writer.Header().Set("X-Content-Type-Options", "nosniff")
	writer.WriteHeader(http.StatusOK)
	if _, err := writer.Write(image.Bytes); err != nil {
		slog.DebugContext(request.Context(), "write credit image response failed", "error", err)
	}
}

func writeUploadError(writer http.ResponseWriter, err error) {
	if errors.Is(err, errImageTooLarge) {
		response.Error(writer, http.StatusRequestEntityTooLarge, "The image is too large.")
		return
	}
	response.Error(writer, http.StatusBadRequest, "The upload is invalid.")
}

func writeTopUpError(writer http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrProofUnavailable), errors.Is(err, domain.ErrPaymentQRCodeUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "The image is unavailable right now.")
	case errors.Is(err, domain.ErrPaymentDetailsMissing):
		response.Error(writer, http.StatusNotFound, "Top ups are not available yet.")
	case errors.Is(err, domain.ErrInvalidTopUpAmount):
		response.Error(writer, http.StatusUnprocessableEntity, "Choose an amount from 50 to 5,000 credits.")
	case errors.Is(err, domain.ErrInvalidPayerReference):
		response.Error(writer, http.StatusUnprocessableEntity, "Check the reference number and try again.")
	case errors.Is(err, domain.ErrTooManyPendingTopUps):
		response.Error(writer, http.StatusConflict, "Wait for your pending top ups to be reviewed.")
	case errors.Is(err, domain.ErrUnsupportedImage):
		response.Error(writer, http.StatusUnsupportedMediaType, "Use a JPEG or PNG image.")
	case errors.Is(err, domain.ErrInvalidImage):
		response.Error(writer, http.StatusUnprocessableEntity, "Add a screenshot of your payment.")
	case errors.Is(err, domain.ErrTopUpNotFound):
		response.Error(writer, http.StatusNotFound, "This top up was not found.")
	case errors.Is(err, domain.ErrTopUpAlreadyReviewed):
		response.Error(writer, http.StatusConflict, "This top up was already reviewed.")
	case errors.Is(err, domain.ErrRejectionReasonRequired):
		response.Error(writer, http.StatusUnprocessableEntity, "Add a reason for the rejection.")
	case errors.Is(err, domain.ErrRejectionReasonTooLong):
		response.Error(writer, http.StatusUnprocessableEntity, "Keep the reason to 500 characters or fewer.")
	case errors.Is(err, domain.ErrInvalidPaymentDetails):
		response.Error(writer, http.StatusUnprocessableEntity, "Enter the bank name, account name and account number.")
	case errors.Is(err, domain.ErrPaymentQRCodeRequired):
		response.Error(writer, http.StatusUnprocessableEntity, "Add the payment QR code.")
	case errors.Is(err, domain.ErrInvalidTopUpStatus):
		response.Error(writer, http.StatusUnprocessableEntity, "The review request is invalid.")
	case errors.Is(err, creditapp.ErrServiceUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "Top ups are unavailable right now. Try again.")
	default:
		response.Error(writer, http.StatusInternalServerError, "Top ups are unavailable right now. Try again.")
	}
}
