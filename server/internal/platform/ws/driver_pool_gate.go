package ws

import (
	"context"
	"log/slog"
	"net/http"
	"time"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
)

const (
	_driverAccessTimeout      = 3 * time.Second
	_driverPoolRecheckPeriod  = 5 * time.Second
	_driverRealtimeRefusedMsg = "This driver account cannot receive ride requests."
)

// driverPoolGate filters shared ride requests on one driver connection. The
// subscription to the shared pool is fixed at handshake, so going offline,
// suspension or a lost verification take effect here instead: standing is
// re-read at most once per recheck period, and only when a pool event arrives.
// The gate is owned by the connection write loop and is not safe for
// concurrent use.
type driverPoolGate struct {
	checker   DriverAccessChecker
	driverID  string
	logger    *slog.Logger
	period    time.Duration
	eligible  bool
	checkedAt time.Time
	now       func() time.Time
}

func (handler *Handler) driverPoolGate(
	ctx context.Context,
	identity security.Identity,
) (*driverPoolGate, error) {
	if handler.driverAccess == nil || handler.protocol != nil || identity.Role != "driver" {
		return nil, nil
	}
	checkCtx, cancel := context.WithTimeout(ctx, _driverAccessTimeout)
	defer cancel()
	access, err := handler.driverAccess.DriverAccess(checkCtx, identity.Subject)
	if err != nil {
		return nil, err
	}
	if !access.Allowed {
		return nil, &HandshakeError{StatusCode: http.StatusForbidden, Message: _driverRealtimeRefusedMsg}
	}
	return &driverPoolGate{
		checker:   handler.driverAccess,
		driverID:  identity.Subject,
		logger:    handler.logger,
		period:    _driverPoolRecheckPeriod,
		eligible:  access.PoolEligible,
		checkedAt: time.Now(),
		now:       time.Now,
	}, nil
}

// gates reports whether the envelope reached this connection only through the
// shared driver pool. Events addressed to the driver directly always pass.
func (gate *driverPoolGate) gates(envelope event.Envelope) bool {
	return envelope.Scope.DriverPool && envelope.Scope.DriverID != gate.driverID
}

// allow returns whether a pool event is delivered and whether the connection
// stays open. A failed lookup withholds pool events without closing, so a
// brief database outage does not drop drivers who are still eligible.
func (gate *driverPoolGate) allow(ctx context.Context) (deliver bool, keepOpen bool) {
	if gate.now().Sub(gate.checkedAt) < gate.period {
		return gate.eligible, true
	}
	checkCtx, cancel := context.WithTimeout(ctx, _driverAccessTimeout)
	defer cancel()
	access, err := gate.checker.DriverAccess(checkCtx, gate.driverID)
	gate.checkedAt = gate.now()
	if err != nil {
		gate.logger.WarnContext(ctx, "recheck driver realtime access failed", "error", err)
		gate.eligible = false
		return false, true
	}
	if !access.Allowed {
		return false, false
	}
	gate.eligible = access.PoolEligible
	return gate.eligible, true
}
