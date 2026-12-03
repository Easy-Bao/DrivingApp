package app

import (
	"context"
	"encoding/json"
	"sort"
	"strings"
	"sync"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_defaultEmptyDriverCacheTTL = 15 * time.Second
	_defaultMaxEmptyDrivers     = 10_000
	_defaultAssignmentTTL       = 15 * time.Second
	_defaultMaxAssignments      = 50_000
)

// MemoryProjection keeps the small active-assignment index needed by high
// frequency driver telemetry. It is a routing hint only; ride authorization
// continues to use the PostgreSQL-backed authority in assignment.Resolver.
//
// Entries are fed by cross-node events that can be lost, so each one expires
// after a short time and the whole index is dropped when the event stream
// reconnects. An expired entry is a cache miss that reloads the driver from
// the authority, which bounds how long a missed trip end can keep routing a
// driver's location to a former passenger.
type MemoryProjection struct {
	mu              sync.RWMutex
	byRide          map[string]projectedAssignment
	byDriver        map[string]map[string]struct{}
	emptyDrivers    map[string]time.Time
	emptyTTL        time.Duration
	maxEmptyDrivers int
	assignmentTTL   time.Duration
	maxAssignments  int
	now             func() time.Time
}

type projectedAssignment struct {
	value    Assignment
	cachedAt time.Time
}

var (
	_ Projection         = (*MemoryProjection)(nil)
	_ event.GapAwareSink = (*MemoryProjection)(nil)
)

func NewMemoryProjection() *MemoryProjection {
	return &MemoryProjection{
		byRide:          make(map[string]projectedAssignment),
		byDriver:        make(map[string]map[string]struct{}),
		emptyDrivers:    make(map[string]time.Time),
		emptyTTL:        _defaultEmptyDriverCacheTTL,
		maxEmptyDrivers: _defaultMaxEmptyDrivers,
		assignmentTTL:   _defaultAssignmentTTL,
		maxAssignments:  _defaultMaxAssignments,
		now:             time.Now,
	}
}

// ResetAfterEventGap drops every cached assignment. The event subscriber calls
// it after reconnecting, because lifecycle events published while it was
// disconnected never arrive.
func (projection *MemoryProjection) ResetAfterEventGap() {
	if projection == nil {
		return
	}
	projection.mu.Lock()
	defer projection.mu.Unlock()
	clear(projection.byRide)
	clear(projection.byDriver)
	clear(projection.emptyDrivers)
}

func (projection *MemoryProjection) freshLocked(entry projectedAssignment, now time.Time) bool {
	ttl := projection.assignmentTTL
	if ttl <= 0 {
		ttl = _defaultAssignmentTTL
	}
	return now.Sub(entry.cachedAt) < ttl
}

// Publish applies only ride lifecycle events. Location and chat events do not
// affect assignment routing and are ignored.
func (projection *MemoryProjection) Publish(envelope event.Envelope) {
	if projection == nil {
		return
	}
	switch envelope.Type {
	case event.RideMatched:
		status := rideStatus(envelope.Payload)
		if status == "" {
			status = "assigned"
		}
		if !(Assignment{Status: status}).Active() {
			projection.remove(envelope.Scope.RideID)
			return
		}
		projection.upsert(envelope.Scope, status)
	case event.RideStatusChanged:
		status := rideStatus(envelope.Payload)
		if status == "" {
			return
		}
		if !(Assignment{Status: status}).Active() {
			projection.remove(envelope.Scope.RideID)
			return
		}
		projection.upsert(envelope.Scope, status)
	}
}

func (projection *MemoryProjection) ForRide(
	_ context.Context,
	rideID string,
) (Assignment, bool, error) {
	projection.mu.RLock()
	defer projection.mu.RUnlock()
	entry, found := projection.byRide[rideID]
	if !found || !entry.value.Active() || !projection.freshLocked(entry, projection.currentTime()) {
		return Assignment{}, false, nil
	}
	return entry.value, true, nil
}

func (projection *MemoryProjection) ForDriver(
	ctx context.Context,
	driverID string,
) ([]Assignment, error) {
	values, _, err := projection.ForDriverCached(ctx, driverID)
	return values, err
}

func (projection *MemoryProjection) ForDriverCached(
	_ context.Context,
	driverID string,
) ([]Assignment, bool, error) {
	projection.mu.RLock()
	defer projection.mu.RUnlock()

	now := projection.currentTime()
	if rides := projection.byDriver[driverID]; len(rides) > 0 {
		rideIDs := make([]string, 0, len(rides))
		for rideID := range rides {
			rideIDs = append(rideIDs, rideID)
		}
		sort.Strings(rideIDs)
		values := make([]Assignment, 0, len(rideIDs))
		for _, rideID := range rideIDs {
			entry := projection.byRide[rideID]
			if !projection.freshLocked(entry, now) {
				// One expired ride makes the whole slice suspect; reload it.
				return []Assignment{}, false, nil
			}
			values = append(values, entry.value)
		}
		return values, true, nil
	}
	if expiresAt, knownEmpty := projection.emptyDrivers[driverID]; knownEmpty && now.Before(expiresAt) {
		return []Assignment{}, true, nil
	}
	return []Assignment{}, false, nil
}

// Remember refreshes one driver's routing slice from the authoritative ride
// query. Clearing that slice first prevents a stale in-memory assignment from
// surviving a cache miss or process restart recovery. Non-active rides are
// excluded because this projection tracks active telemetry routing only.
func (projection *MemoryProjection) Remember(driverID string, values []Assignment) {
	if projection == nil || driverID == "" {
		return
	}
	projection.mu.Lock()
	defer projection.mu.Unlock()
	for rideID := range projection.byDriver[driverID] {
		if entry, found := projection.byRide[rideID]; found && entry.value.DriverID == driverID {
			delete(projection.byRide, rideID)
		}
	}
	delete(projection.byDriver, driverID)
	delete(projection.emptyDrivers, driverID)
	stored := 0
	for _, value := range values {
		missingRideID := value.RideID == ""
		wrongDriver := value.DriverID != driverID
		missingPassengerID := value.PassengerID == ""
		if missingRideID || wrongDriver || missingPassengerID || !value.Active() {
			continue
		}
		projection.upsertLocked(value)
		stored++
	}
	if stored == 0 {
		projection.rememberEmptyLocked(driverID)
	}
}

func (projection *MemoryProjection) rememberEmptyLocked(driverID string) {
	ttl := projection.emptyTTL
	if ttl <= 0 {
		ttl = _defaultEmptyDriverCacheTTL
	}
	now := projection.currentTime()
	maxEntries := projection.maxEmptyDrivers
	if maxEntries <= 0 {
		maxEntries = _defaultMaxEmptyDrivers
	}
	if len(projection.emptyDrivers) >= maxEntries {
		for id, expiresAt := range projection.emptyDrivers {
			if !now.Before(expiresAt) {
				delete(projection.emptyDrivers, id)
			}
		}
		if len(projection.emptyDrivers) >= maxEntries {
			var oldestID string
			var oldestExpiry time.Time
			found := false
			for id, expiresAt := range projection.emptyDrivers {
				if !found || expiresAt.Before(oldestExpiry) {
					oldestID = id
					oldestExpiry = expiresAt
					found = true
				}
			}
			if found {
				delete(projection.emptyDrivers, oldestID)
			}
		}
	}
	projection.emptyDrivers[driverID] = now.Add(ttl)
}

func (projection *MemoryProjection) currentTime() time.Time {
	if projection != nil && projection.now != nil {
		return projection.now()
	}
	return time.Now()
}

func (projection *MemoryProjection) upsert(scope event.Scope, status string) {
	missingRideID := scope.RideID == ""
	missingDriverID := scope.DriverID == ""
	missingPassengerID := scope.PassengerID == ""
	if missingRideID || missingDriverID || missingPassengerID {
		return
	}
	value := Assignment{
		RideID:      scope.RideID,
		DriverID:    scope.DriverID,
		PassengerID: scope.PassengerID,
		Status:      status,
	}
	if !value.Active() {
		return
	}

	projection.mu.Lock()
	defer projection.mu.Unlock()
	projection.upsertLocked(value)
}

func (projection *MemoryProjection) upsertLocked(value Assignment) {
	previous, found := projection.byRide[value.RideID]
	if found && previous.value.DriverID != value.DriverID {
		projection.removeDriverAssignment(previous.value.DriverID, value.RideID)
	}
	now := projection.currentTime()
	if !found {
		projection.makeRoomLocked(now)
	}
	delete(projection.emptyDrivers, value.DriverID)
	projection.byRide[value.RideID] = projectedAssignment{value: value, cachedAt: now}
	if projection.byDriver[value.DriverID] == nil {
		projection.byDriver[value.DriverID] = make(map[string]struct{})
	}
	projection.byDriver[value.DriverID][value.RideID] = struct{}{}
}

func (projection *MemoryProjection) remove(rideID string) {
	if rideID == "" {
		return
	}
	projection.mu.Lock()
	defer projection.mu.Unlock()
	if entry, found := projection.byRide[rideID]; found {
		projection.removeDriverAssignment(entry.value.DriverID, rideID)
		delete(projection.byRide, rideID)
	}
}

// makeRoomLocked keeps the index under its size limit. Expired entries go
// first; when every entry is still fresh, the oldest one is dropped and will
// be reloaded from the authority on its next use.
func (projection *MemoryProjection) makeRoomLocked(now time.Time) {
	limit := projection.maxAssignments
	if limit <= 0 {
		limit = _defaultMaxAssignments
	}
	if len(projection.byRide) < limit {
		return
	}
	for rideID, entry := range projection.byRide {
		if !projection.freshLocked(entry, now) {
			projection.removeDriverAssignment(entry.value.DriverID, rideID)
			delete(projection.byRide, rideID)
		}
	}
	for len(projection.byRide) >= limit {
		var oldestID string
		var oldest projectedAssignment
		for rideID, entry := range projection.byRide {
			if oldestID == "" || entry.cachedAt.Before(oldest.cachedAt) {
				oldestID, oldest = rideID, entry
			}
		}
		projection.removeDriverAssignment(oldest.value.DriverID, oldestID)
		delete(projection.byRide, oldestID)
	}
}

func (projection *MemoryProjection) removeDriverAssignment(driverID, rideID string) {
	rides := projection.byDriver[driverID]
	delete(rides, rideID)
	if len(rides) == 0 {
		delete(projection.byDriver, driverID)
	}
}

func rideStatus(payload []byte) string {
	var value struct {
		Ride struct {
			Status string `json:"status"`
		} `json:"ride"`
	}
	if json.Unmarshal(payload, &value) != nil {
		return ""
	}
	return strings.ToLower(strings.TrimSpace(value.Ride.Status))
}
