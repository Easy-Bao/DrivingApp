package http

import (
	"errors"
	"net/http"
	"strconv"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/review/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/review/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

type Handler struct {
	service  *application.Service
	verifier *security.TokenManager
}

type Dependencies struct {
	Service       *application.Service
	Verifier      *security.TokenManager
	RouteSecurity *middleware.RouteSecurity
}

func NewHandler(dependencies Dependencies) *Handler {
	return &Handler{service: dependencies.Service, verifier: dependencies.Verifier}
}

func (handler *Handler) DriverReviews(writer http.ResponseWriter, request *http.Request) {
	if _, ok := middleware.AuthenticatedUserID(request, handler.verifier); !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	driverID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid driver id")
	if !ok {
		return
	}
	scope := "driver-reviews:" + strconv.Itoa(driverID)
	page, err := sharedrequest.ParseCursorPagination(request.URL.Query(), 20, 100, scope)
	if err != nil {
		response.Error(writer, http.StatusBadRequest, "invalid pagination")
		return
	}
	limit := page.Limit
	if page.Enabled {
		limit++
	}
	items, err := handler.service.DriverReviews(request.Context(), driverID, domain.ReviewQuery{Limit: limit, Offset: page.Offset, BeforeCreatedAt: page.BeforeCreatedAt, BeforeID: page.BeforeID})
	if err != nil {
		if errors.Is(err, application.ErrPersistenceUnavailable) {
			response.Error(writer, http.StatusServiceUnavailable, "Driver reviews are temporarily unavailable.")
			return
		}
		response.Error(writer, http.StatusInternalServerError, "Driver reviews are temporarily unavailable.")
		return
	}
	if page.Enabled {
		next := ""
		if len(items) > page.Limit {
			last := items[page.Limit-1]
			next, err = sharedrequest.EncodeListCursor(scope, last.CreatedAt, last.ID)
			if err != nil {
				response.Error(writer, http.StatusInternalServerError, "Driver reviews are temporarily unavailable.")
				return
			}
		}
		response.CompressibleJSON(writer, request, response.NewCursorPage(NewPublicReviewResponses(items), page.Limit, next))
		return
	}
	response.CompressibleJSON(writer, request, NewPublicReviewResponses(items))
}

func (handler *Handler) DriverSummary(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid driver id")
	if !ok {
		return
	}
	summary, err := handler.service.DriverSummary(request.Context(), driverID)
	switch {
	case errors.Is(err, domain.ErrDriverNotFound):
		response.Error(writer, http.StatusNotFound, "driver not found")
	case errors.Is(err, application.ErrPersistenceUnavailable):
		response.Error(writer, http.StatusServiceUnavailable, "Driver details are temporarily unavailable.")
	case err != nil:
		response.Error(writer, http.StatusInternalServerError, "Driver details are temporarily unavailable.")
	default:
		response.JSON(writer, http.StatusOK, NewDriverSummaryResponse(summary))
	}
}

func (handler *Handler) PassengerDriverReviewForRide(writer http.ResponseWriter, request *http.Request) {
	passengerID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	rideID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid ride id")
	if !ok {
		return
	}
	item, err := handler.service.PassengerDriverReviewForRide(request.Context(), rideID, passengerID)
	if err != nil {
		switch {
		case errors.Is(err, domain.ErrReviewNotAllowed):
			response.Error(writer, http.StatusNotFound, "review not found")
		case errors.Is(err, domain.ErrReviewNotFound):
			writer.WriteHeader(http.StatusNoContent)
		case errors.Is(err, application.ErrPersistenceUnavailable):
			response.Error(writer, http.StatusServiceUnavailable, "Review service is temporarily unavailable.")
		default:
			response.Error(writer, http.StatusInternalServerError, "Review status is temporarily unavailable.")
		}
		return
	}
	response.JSON(writer, http.StatusOK, NewReviewResponse(item))
}

func (handler *Handler) CreateReview(writer http.ResponseWriter, request *http.Request) {
	passengerID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	driverID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid driver id")
	if !ok {
		return
	}
	var input ReviewRequest
	if sharedrequest.DecodeJSONV2(writer, request, &input, 16<<10) != nil || input.RideID <= 0 {
		response.Error(writer, http.StatusBadRequest, "invalid review")
		return
	}
	item, err := handler.service.CreateReview(request.Context(), domain.Review{
		RideID:      input.RideID,
		DriverID:    driverID,
		PassengerID: passengerID,
		Rating:      input.Rating,
		Comment:     input.Comment,
	})
	if err != nil {
		response.Error(writer, reviewErrorStatus(err), safeReviewError(err))
		return
	}
	response.JSON(writer, createdStatus(item.AlreadySubmitted), NewReviewResponse(item))
}

func (handler *Handler) CreatePassengerReview(writer http.ResponseWriter, request *http.Request) {
	driverID, ok := middleware.AuthenticatedUserID(request, handler.verifier)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "unauthorized")
		return
	}
	passengerID, ok := sharedrequest.PositiveIntParam(writer, request, "id", "invalid passenger id")
	if !ok {
		return
	}
	var input ReviewRequest
	if sharedrequest.DecodeJSONV2(writer, request, &input, 16<<10) != nil || input.RideID <= 0 {
		response.Error(writer, http.StatusBadRequest, "invalid review")
		return
	}
	item, err := handler.service.CreatePassengerReview(request.Context(), domain.PassengerReview{
		RideID:      input.RideID,
		DriverID:    driverID,
		PassengerID: passengerID,
		Rating:      input.Rating,
		Comment:     input.Comment,
	})
	if err != nil {
		response.Error(writer, reviewErrorStatus(err), safeReviewError(err))
		return
	}
	response.JSON(writer, createdStatus(item.AlreadySubmitted), NewPassengerReviewResponse(item))
}

func reviewErrorStatus(err error) int {
	switch {
	case errors.Is(err, domain.ErrReviewNotAllowed),
		errors.Is(err, domain.ErrInvalidRating),
		errors.Is(err, domain.ErrInvalidComment):
		return http.StatusBadRequest
	case errors.Is(err, application.ErrPersistenceUnavailable):
		return http.StatusServiceUnavailable
	default:
		return http.StatusInternalServerError
	}
}

func safeReviewError(err error) string {
	switch {
	case errors.Is(err, domain.ErrReviewNotAllowed):
		return "Reviews are available after a completed ride."
	case errors.Is(err, domain.ErrInvalidRating):
		return "Rating must be between 1 and 5."
	case errors.Is(err, domain.ErrInvalidComment):
		return "Review comments must be 1000 characters or fewer."
	case errors.Is(err, application.ErrPersistenceUnavailable):
		return "Review service is temporarily unavailable."
	default:
		return "The review could not be submitted. Please try again."
	}
}

func createdStatus(alreadySubmitted bool) int {
	if alreadySubmitted {
		return http.StatusOK
	}
	return http.StatusCreated
}
