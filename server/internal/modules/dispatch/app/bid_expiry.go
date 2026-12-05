package app

import (
	"context"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

func (service *Service) ExpireElapsedSessions(ctx context.Context) (int64, error) {
	if service == nil || service.expireSessions == nil {
		return 0, ErrPersistenceUnavailable
	}
	expired, err := service.expireSessions(ctx, service.now().UTC(), 200)
	if service.eventPublisher == nil || len(expired) == 0 {
		return int64(len(expired)), err
	}

	publishCtx, cancel := context.WithTimeout(ctx, _dispatchEventPublishTimeout)
	defer cancel()
	for _, session := range expired {
		if publishCtx.Err() != nil {
			service.log().WarnContext(ctx, "expiry event delivery timed out", "error", publishCtx.Err())
			break
		}
		payload := map[string]any{"session": map[string]any{"id": session.ID, "status": "expired"}}
		service.publishEvent(publishCtx, event.RideOfferUpdated, event.Scope{
			PassengerID: positiveIdentifier(session.PassengerID),
			DriverID:    positiveIdentifier(session.TargetDriverID),
		}, payload)
		seenDrivers := map[int]struct{}{session.TargetDriverID: {}}
		for _, driverID := range session.OfferDriverIDs {
			if publishCtx.Err() != nil {
				break
			}
			if _, seen := seenDrivers[driverID]; seen {
				continue
			}
			seenDrivers[driverID] = struct{}{}
			service.publishEvent(publishCtx, event.RideOfferUpdated, event.Scope{
				DriverID: positiveIdentifier(driverID),
			}, payload)
		}
	}
	return int64(len(expired)), err
}
