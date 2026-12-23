package http

import (
	"strings"
	"time"
	"unicode/utf8"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/review/domain"
)

type ReviewResponse struct {
	ID            int     `json:"id"`
	RideID        int     `json:"ride_id"`
	DriverID      int     `json:"driver_id"`
	PassengerID   int     `json:"passenger_id"`
	PassengerName string  `json:"passenger_name,omitempty"`
	Rating        float64 `json:"rating"`
	Comment       string  `json:"comment,omitempty"`
	CreatedAt     string  `json:"created_at"`
}

type PassengerReviewResponse struct {
	ID          int     `json:"id"`
	RideID      int     `json:"ride_id"`
	DriverID    int     `json:"driver_id"`
	PassengerID int     `json:"passenger_id"`
	Rating      float64 `json:"rating"`
	Comment     string  `json:"comment,omitempty"`
	CreatedAt   string  `json:"created_at"`
}

func NewReviewResponses(reviews []domain.Review) []ReviewResponse {
	if reviews == nil {
		return nil
	}
	responses := make([]ReviewResponse, 0, len(reviews))
	for _, review := range reviews {
		responses = append(responses, NewReviewResponse(review))
	}
	return responses
}

func NewReviewResponse(review domain.Review) ReviewResponse {
	return ReviewResponse{
		ID:            review.ID,
		RideID:        review.RideID,
		DriverID:      review.DriverID,
		PassengerID:   review.PassengerID,
		PassengerName: review.PassengerName,
		Rating:        review.Rating,
		Comment:       review.Comment,
		CreatedAt:     review.CreatedAt,
	}
}

func NewPassengerReviewResponse(review domain.PassengerReview) PassengerReviewResponse {
	return PassengerReviewResponse{
		ID:          review.ID,
		RideID:      review.RideID,
		DriverID:    review.DriverID,
		PassengerID: review.PassengerID,
		Rating:      review.Rating,
		Comment:     review.Comment,
		CreatedAt:   review.CreatedAt,
	}
}

type DriverSummaryResponse struct {
	DriverID       int     `json:"driver_id"`
	IsVerified     bool    `json:"is_verified"`
	AverageRating  float64 `json:"average_rating"`
	RatingCount    int     `json:"rating_count"`
	CompletedRides int     `json:"completed_rides"`
	DrivingSince   string  `json:"driving_since,omitempty"`
}

func NewDriverSummaryResponse(summary domain.DriverSummary) DriverSummaryResponse {
	drivingSince := ""
	if !summary.DrivingSince.IsZero() {
		drivingSince = summary.DrivingSince.UTC().Format(time.DateOnly)
	}
	return DriverSummaryResponse{
		DriverID:       summary.DriverID,
		IsVerified:     summary.IsVerified,
		AverageRating:  summary.AverageRating,
		RatingCount:    summary.RatingCount,
		CompletedRides: summary.CompletedRides,
		DrivingSince:   drivingSince,
	}
}

type PublicReviewResponse struct {
	ID            int     `json:"id"`
	DriverID      int     `json:"driver_id"`
	PassengerName string  `json:"passenger_name,omitempty"`
	Rating        float64 `json:"rating"`
	Comment       string  `json:"comment,omitempty"`
	CreatedAt     string  `json:"created_at"`
}

func NewPublicReviewResponses(reviews []domain.Review) []PublicReviewResponse {
	if reviews == nil {
		return nil
	}
	responses := make([]PublicReviewResponse, 0, len(reviews))
	for _, review := range reviews {
		responses = append(responses, PublicReviewResponse{
			ID:            review.ID,
			DriverID:      review.DriverID,
			PassengerName: shortReviewerName(review.PassengerName),
			Rating:        review.Rating,
			Comment:       review.Comment,
			CreatedAt:     reviewDay(review.CreatedAt),
		})
	}
	return responses
}

func shortReviewerName(name string) string {
	parts := strings.Fields(name)
	switch len(parts) {
	case 0:
		return ""
	case 1:
		return parts[0]
	}
	initial, _ := utf8.DecodeRuneInString(parts[len(parts)-1])
	return parts[0] + " " + string(initial) + "."
}

// reviewDay exposes only the UTC date to limit correlation with ride times.
func reviewDay(createdAt string) string {
	for _, layout := range []string{time.RFC3339Nano, time.RFC3339} {
		if parsed, err := time.Parse(layout, createdAt); err == nil {
			return parsed.UTC().Format(time.DateOnly)
		}
	}
	return ""
}
