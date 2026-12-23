package postgres

import (
	"context"
	"fmt"
	"time"

	adminapp "github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/database/pgutil"
	databasepostgres "github.com/Easy-Bao/DrivingApp/server/internal/platform/database/sqlc"
	"github.com/jackc/pgx/v5/pgtype"
)

var _ adminapp.TripReader = (*StatsReader)(nil)

func tripPlace(name string, latitude, longitude pgtype.Float8) domain.TripPlace {
	place := domain.TripPlace{Name: name}
	if latitude.Valid && longitude.Valid {
		place.Point = &domain.Coordinate{Latitude: latitude.Float64, Longitude: longitude.Float64}
	}
	return place
}

func tripFromRow(row databasepostgres.ListAdminTripsRow) domain.Trip {
	trip := domain.Trip{
		ID:              int(row.ID),
		Reference:       row.BookingReference,
		Status:          row.Status,
		Fare:            row.FareAmount,
		RideType:        row.RideType,
		PaymentMethod:   row.PaymentMethod,
		Pickup:          tripPlace(row.PickupName, row.PickupLatitude, row.PickupLongitude),
		Dropoff:         tripPlace(row.DropoffName, row.DropoffLatitude, row.DropoffLongitude),
		DistanceKm:      pgutil.OptionalFloat64(row.DistanceKm),
		DurationMinutes: pgutil.OptionalFloat64(row.DurationMinutes),
		RequestedAt:     row.CreatedAt.Time,
		CompletedAt:     pgutil.OptionalTime(row.CompletedAt),
		Passenger: domain.TripParty{
			ID:    int(row.PassengerID),
			Name:  row.PassengerName,
			Phone: row.PassengerPhone,
		},
		VehicleType: row.VehicleType,
		PlateNumber: row.PlateNumber,
	}
	if row.DriverID > 0 {
		trip.Driver = &domain.TripParty{ID: int(row.DriverID), Name: row.DriverName, Phone: row.DriverPhone}
	}
	if row.Status == "cancelled" {
		trip.Cancellation = &domain.TripCancellation{
			Reason:         row.CancellationReason,
			Responsibility: row.CancellationResponsibility,
			Details:        row.CancellationDetails,
			CancelledBy:    row.CancelledByRole,
		}
	}
	return trip
}

func (reader *StatsReader) Trips(
	ctx context.Context,
	view domain.TripView,
	rideID int,
	query domain.ListQuery,
	limit int,
) ([]domain.Trip, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	params := databasepostgres.ListAdminTripsParams{
		View:     string(view),
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.TripListLimit+1),
	}
	if rideID > 0 {
		dbRideID, err := pgutil.ToPositiveInt32(rideID, "ride id")
		if err != nil {
			return []domain.Trip{}, nil
		}
		params.RideID = pgtype.Int4{Int32: dbRideID, Valid: true}
	}
	rows, err := reader.queries.ListAdminTrips(ctx, params)
	if err != nil {
		return nil, fmt.Errorf("read trips: %w", err)
	}
	trips := make([]domain.Trip, 0, len(rows))
	cancelled := make([]int32, 0, len(rows))
	for _, row := range rows {
		trips = append(trips, tripFromRow(row))
		if row.Status == "cancelled" {
			cancelled = append(cancelled, row.ID)
		}
	}
	reviews, err := reader.cancellationReviews(ctx, cancelled)
	if err != nil {
		return nil, err
	}
	for index := range trips {
		if review, ok := reviews[int32(trips[index].ID)]; ok && trips[index].Cancellation != nil {
			trips[index].Cancellation.Review = &review
		}
	}
	return trips, nil
}

func (reader *StatsReader) TripEvents(ctx context.Context, rideID int) ([]domain.TripEvent, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	dbRideID, err := pgutil.ToPositiveInt32(rideID, "ride id")
	if err != nil {
		return nil, err
	}
	rows, err := reader.queries.ListAdminTripEvents(ctx, dbRideID)
	if err != nil {
		return nil, fmt.Errorf("read trip events: %w", err)
	}
	events := make([]domain.TripEvent, 0, len(rows))
	for _, row := range rows {
		events = append(events, domain.TripEvent{
			ID:             row.ID,
			Type:           row.EventType,
			FromStatus:     row.FromStatus,
			ToStatus:       row.ToStatus,
			Reason:         row.Reason,
			Responsibility: row.Responsibility,
			Details:        row.Details,
			At:             row.CreatedAt.Time,
			ActorName:      row.ActorName,
			ActorRole:      row.ActorRole,
		})
	}
	return events, nil
}

func (reader *StatsReader) BidSessions(
	ctx context.Context,
	view domain.BidSessionView,
	query domain.ListQuery,
	now time.Time,
	limit int,
) ([]domain.BidSession, error) {
	if err := reader.validate(); err != nil {
		return nil, err
	}
	cursorAt, cursorID := listCursorParams(query)
	rows, err := reader.queries.ListAdminBidSessions(ctx, databasepostgres.ListAdminBidSessionsParams{
		View:     string(view),
		Now:      pgutil.ToTimestamptz(now),
		CursorAt: cursorAt,
		CursorID: cursorID,
		Search:   query.SearchPattern(),
		SearchID: query.SearchRecordID(),
		RowLimit: clampRowLimit(limit, adminapp.TripListLimit+1),
	})
	if err != nil {
		return nil, fmt.Errorf("read bid sessions: %w", err)
	}
	sessions := make([]domain.BidSession, 0, len(rows))
	ids := make([]int32, 0, len(rows))
	positions := make(map[int32]int, len(rows))
	for _, row := range rows {
		session := domain.BidSession{
			ID:               int(row.ID),
			Reference:        row.BookingReference,
			Status:           row.Status,
			RideType:         row.RideType,
			Pickup:           row.PickupName,
			Dropoff:          row.DropoffName,
			Note:             row.PassengerNote,
			DistanceKm:       row.DistanceKm,
			DurationMinutes:  row.DurationMinutes,
			OfferedFare:      row.OfferedFare,
			FareDiscount:     row.FareDiscount,
			ExpiresAt:        row.ExpiresAt.Time,
			CreatedAt:        row.CreatedAt.Time,
			Passenger:        domain.TripParty{ID: int(row.PassengerID), Name: row.PassengerName, Phone: row.PassengerPhone},
			AcceptedDriverID: int(row.AcceptedDriverID),
			Offers:           []domain.BidOffer{},
		}
		if row.TargetDriverID > 0 {
			session.TargetDriver = &domain.TripParty{ID: int(row.TargetDriverID), Name: row.TargetDriverName}
		}
		positions[row.ID] = len(sessions)
		ids = append(ids, row.ID)
		sessions = append(sessions, session)
	}
	if len(ids) == 0 {
		return sessions, nil
	}
	offers, err := reader.queries.ListAdminBidOffers(ctx, ids)
	if err != nil {
		return nil, fmt.Errorf("read bid offers: %w", err)
	}
	for _, offer := range offers {
		position, ok := positions[offer.SessionID]
		if !ok {
			continue
		}
		sessions[position].Offers = append(sessions[position].Offers, domain.BidOffer{
			ID:          int(offer.ID),
			DriverID:    int(offer.DriverID),
			DriverName:  offer.DriverName,
			PlateNumber: offer.PlateNumber,
			VehicleType: offer.VehicleType,
			Fare:        offer.ProposedFare,
			Status:      offer.Status,
			CreatedAt:   offer.CreatedAt.Time,
		})
	}
	return sessions, nil
}
