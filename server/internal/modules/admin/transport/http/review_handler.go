package http

import (
	"errors"
	"net/http"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	sharedrequest "github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/request"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
)

type reviewResponse struct {
	Kind         string     `json:"kind"`
	ID           int        `json:"id"`
	RideID       int        `json:"ride_id"`
	Reference    string     `json:"reference"`
	AuthorID     int        `json:"author_id"`
	AuthorName   string     `json:"author_name"`
	SubjectID    int        `json:"subject_id"`
	SubjectName  string     `json:"subject_name"`
	Rating       float64    `json:"rating"`
	Comment      string     `json:"comment"`
	CreatedAt    string     `json:"created_at"`
	Hidden       bool       `json:"hidden"`
	HiddenReason string     `json:"hidden_reason"`
	HiddenAt     *time.Time `json:"hidden_at"`
	HiddenByName string     `json:"hidden_by_name"`
}

type hideReviewRequest struct {
	Reason string `json:"reason"`
}

func (handler *Handler) reviewsReady(w http.ResponseWriter) bool {
	if handler == nil || handler.reviews == nil {
		response.Error(w, http.StatusInternalServerError, "Reviews are temporarily unavailable.")
		return false
	}
	return true
}

func writeReviewError(w http.ResponseWriter, err error) {
	switch {
	case errors.Is(err, domain.ErrReviewNotFound):
		response.Error(w, http.StatusNotFound, "This review was not found.")
	case errors.Is(err, domain.ErrReviewHasNoComment):
		response.Error(w, http.StatusConflict, "This review has no comment to hide.")
	case errors.Is(err, domain.ErrReviewNotHidden):
		response.Error(w, http.StatusConflict, "This comment is not hidden.")
	case errors.Is(err, domain.ErrReviewNoteRequired):
		response.Error(w, http.StatusUnprocessableEntity, "Add a reason for hiding this comment.")
	case errors.Is(err, domain.ErrReviewNoteTooLong):
		response.Error(w, http.StatusUnprocessableEntity, "The reason is too long.")
	default:
		response.Error(w, http.StatusInternalServerError, "Reviews are temporarily unavailable.")
	}
}

func (handler *Handler) Reviews(w http.ResponseWriter, r *http.Request) {
	if !handler.reviewsReady(w) {
		return
	}
	reviews, hasMore, err := handler.reviews.Reviews(r.Context())
	if err != nil {
		writeReviewError(w, err)
		return
	}
	items := make([]reviewResponse, 0, len(reviews))
	for _, review := range reviews {
		items = append(items, reviewResponse{
			Kind:         string(review.Kind),
			ID:           review.ID,
			RideID:       review.RideID,
			Reference:    review.Reference,
			AuthorID:     review.AuthorID,
			AuthorName:   review.AuthorName,
			SubjectID:    review.SubjectID,
			SubjectName:  review.SubjectName,
			Rating:       review.Rating,
			Comment:      review.Comment,
			CreatedAt:    review.CreatedAt.UTC().Format(time.RFC3339),
			Hidden:       review.Hidden,
			HiddenReason: review.HiddenReason,
			HiddenAt:     review.HiddenAt,
			HiddenByName: review.HiddenByName,
		})
	}
	response.JSON(w, http.StatusOK, map[string]any{"items": items, "has_more": hasMore})
}

func (handler *Handler) HideReviewComment(w http.ResponseWriter, r *http.Request) {
	if !handler.reviewsReady(w) {
		return
	}
	adminID, ok := handler.adminPrincipal(w, r)
	if !ok {
		return
	}
	reviewID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid review id")
		return
	}
	var payload hideReviewRequest
	if sharedrequest.DecodeJSONV2(w, r, &payload, maxSafetyPayloadBytes) != nil {
		response.Error(w, http.StatusBadRequest, "invalid hide payload")
		return
	}
	if err := handler.reviews.HideComment(r.Context(), reviewID, adminID, payload.Reason); err != nil {
		writeReviewError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}

func (handler *Handler) RestoreReviewComment(w http.ResponseWriter, r *http.Request) {
	if !handler.reviewsReady(w) {
		return
	}
	reviewID, ok := userIDParam(r)
	if !ok {
		response.Error(w, http.StatusBadRequest, "invalid review id")
		return
	}
	if err := handler.reviews.RestoreComment(r.Context(), reviewID); err != nil {
		writeReviewError(w, err)
		return
	}
	w.WriteHeader(http.StatusNoContent)
}
