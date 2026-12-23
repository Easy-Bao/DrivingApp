package app

import (
	"context"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const TripListLimit = 200

type TripReader interface {
	Trips(ctx context.Context, view domain.TripView, rideID int, query domain.ListQuery, limit int) ([]domain.Trip, error)
	TripEvents(ctx context.Context, rideID int) ([]domain.TripEvent, error)
	BidSessions(ctx context.Context, view domain.BidSessionView, query domain.ListQuery, now time.Time, limit int) ([]domain.BidSession, error)
}

type TripService struct {
	reader TripReader
	now    func() time.Time
}

func NewTripService(reader TripReader) *TripService {
	return &TripService{reader: reader, now: time.Now}
}

func (service *TripService) WithClock(now func() time.Time) *TripService {
	service.now = now
	return service
}

func (service *TripService) Trips(
	ctx context.Context,
	view domain.TripView,
	query domain.ListQuery,
) (domain.ListPage[domain.Trip], error) {
	if service == nil || service.reader == nil {
		return domain.ListPage[domain.Trip]{}, fmt.Errorf("list trips: %w", errStoreNotConfigured)
	}
	trips, err := service.reader.Trips(ctx, view, 0, query, TripListLimit+1)
	if err != nil {
		return domain.ListPage[domain.Trip]{}, fmt.Errorf("list trips: %w", err)
	}
	return domain.NewListPage(trips, TripListLimit, func(trip domain.Trip) domain.ListCursor {
		return domain.ListCursor{At: trip.RequestedAt, ID: int64(trip.ID)}
	}), nil
}

func (service *TripService) Trip(ctx context.Context, rideID int) (domain.TripDetail, error) {
	if service == nil || service.reader == nil {
		return domain.TripDetail{}, fmt.Errorf("load trip: %w", errStoreNotConfigured)
	}
	if rideID <= 0 {
		return domain.TripDetail{}, domain.ErrTripNotFound
	}
	trips, err := service.reader.Trips(ctx, domain.TripViewAll, rideID, domain.ListQuery{}, 1)
	if err != nil {
		return domain.TripDetail{}, fmt.Errorf("load trip: %w", err)
	}
	if len(trips) == 0 {
		return domain.TripDetail{}, domain.ErrTripNotFound
	}
	events, err := service.reader.TripEvents(ctx, rideID)
	if err != nil {
		return domain.TripDetail{}, fmt.Errorf("load trip events: %w", err)
	}
	return domain.TripDetail{Trip: trips[0], Events: events}, nil
}

func (service *TripService) BidSessions(
	ctx context.Context,
	view domain.BidSessionView,
	query domain.ListQuery,
) (domain.ListPage[domain.BidSession], error) {
	if service == nil || service.reader == nil {
		return domain.ListPage[domain.BidSession]{}, fmt.Errorf("list bid sessions: %w", errStoreNotConfigured)
	}
	sessions, err := service.reader.BidSessions(ctx, view, query, service.now(), TripListLimit+1)
	if err != nil {
		return domain.ListPage[domain.BidSession]{}, fmt.Errorf("list bid sessions: %w", err)
	}
	return domain.NewListPage(sessions, TripListLimit, func(session domain.BidSession) domain.ListCursor {
		return domain.ListCursor{At: session.CreatedAt, ID: int64(session.ID)}
	}), nil
}
