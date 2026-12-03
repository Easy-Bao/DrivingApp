package app

import (
	"context"
	"fmt"
	"strconv"

	dispatchapplication "github.com/Easy-Bao/DrivingApp/server/internal/modules/dispatch/app"
	websockethub "github.com/Easy-Bao/DrivingApp/server/internal/platform/ws"
)

// driverRealtimeAccess adapts dispatch availability to the realtime
// transport, which identifies drivers by their token subject.
type driverRealtimeAccess struct {
	reader dispatchapplication.DriverRealtimeAccessReader
}

func (access driverRealtimeAccess) DriverAccess(
	ctx context.Context,
	driverID string,
) (websockethub.DriverAccess, error) {
	id, err := strconv.Atoi(driverID)
	if err != nil || id <= 0 {
		return websockethub.DriverAccess{}, nil
	}
	standing, err := access.reader.DriverRealtimeAccess(ctx, id)
	if err != nil {
		return websockethub.DriverAccess{}, fmt.Errorf("read driver realtime access: %w", err)
	}
	return websockethub.DriverAccess{Allowed: standing.Allowed, PoolEligible: standing.Online}, nil
}
