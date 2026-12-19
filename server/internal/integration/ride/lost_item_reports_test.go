//go:build integration

package ride_test

import (
	"errors"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

func TestLostItemReportFlowNotifiesDriverThenPassenger(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedPassenger(t, ctx, 101)
	fixture.seedPassenger(t, ctx, 102)
	fixture.seedDriver(t, ctx, 201)
	fixture.seedDriver(t, ctx, 202)
	rideID := fixture.createRide(t, ctx, 101, 201, "completed", 2000)
	if _, err := fixture.pool.Exec(ctx, "UPDATE rides SET completed_at = now() WHERE id = $1", rideID); err != nil {
		t.Fatalf("mark ride completed: %v", err)
	}
	windowStart := time.Now().Add(-domain.LostItemReportWindow)

	if _, err := fixture.store.CreateLostItemReport(ctx, rideID, 102, "Phone", windowStart); !errors.Is(err, domain.ErrLostItemNotAllowed) {
		t.Fatalf("other passenger report error = %v, want not allowed", err)
	}
	report, err := fixture.store.CreateLostItemReport(ctx, rideID, 101, "Black umbrella", windowStart)
	if err != nil || report.DriverID != 201 || report.Status != domain.LostItemPending {
		t.Fatalf("create report = %+v, %v", report, err)
	}
	if _, err := fixture.store.CreateLostItemReport(ctx, rideID, 101, "Again", windowStart); !errors.Is(err, domain.ErrLostItemAlreadyReported) {
		t.Fatalf("duplicate report error = %v, want already reported", err)
	}
	assertRowCount(t, ctx, fixture.pool, "SELECT count(*) FROM notifications WHERE user_id = $1 AND type = 'lost_item'", 201, 1)

	pending, err := fixture.store.PendingDriverLostItemReports(ctx, 201)
	if err != nil || len(pending) != 1 || pending[0].ID != report.ID || pending[0].DropoffName != "Destination" {
		t.Fatalf("pending = %+v, %v", pending, err)
	}
	if _, err := fixture.store.RespondLostItemReport(ctx, report.ID, 202, domain.LostItemFound, ""); !errors.Is(err, domain.ErrLostItemNotFound) {
		t.Fatalf("other driver answer error = %v, want not found", err)
	}
	answered, err := fixture.store.RespondLostItemReport(ctx, report.ID, 201, domain.LostItemFound, "At the terminal")
	if err != nil || answered.Status != domain.LostItemFound || answered.RespondedAt == "" {
		t.Fatalf("answer = %+v, %v", answered, err)
	}
	if _, err := fixture.store.RespondLostItemReport(ctx, report.ID, 201, domain.LostItemNotFound, ""); !errors.Is(err, domain.ErrLostItemAlreadyAnswered) {
		t.Fatalf("second answer error = %v, want already answered", err)
	}
	assertRowCount(t, ctx, fixture.pool, "SELECT count(*) FROM notifications WHERE user_id = $1 AND type = 'lost_item'", 101, 1)

	seen, err := fixture.store.LostItemReportForRide(ctx, rideID, 101)
	if err != nil || seen.Status != domain.LostItemFound || seen.DriverNote != "At the terminal" {
		t.Fatalf("passenger view = %+v, %v", seen, err)
	}
	if _, err := fixture.store.LostItemReportForRide(ctx, rideID, 102); !errors.Is(err, domain.ErrLostItemNotFound) {
		t.Fatalf("outsider view error = %v, want not found", err)
	}
}

func TestLostItemReportRejectsOldOrUnfinishedRides(t *testing.T) {
	fixture := newPostgresRideFixture(t)
	ctx := t.Context()
	fixture.seedPassenger(t, ctx, 101)
	fixture.seedDriver(t, ctx, 201)
	windowStart := time.Now().Add(-domain.LostItemReportWindow)

	active := fixture.createRide(t, ctx, 101, 201, "in_transit", 2000)
	if _, err := fixture.store.CreateLostItemReport(ctx, active, 101, "Bag", windowStart); !errors.Is(err, domain.ErrLostItemNotAllowed) {
		t.Fatalf("active ride error = %v, want not allowed", err)
	}
	old := fixture.createRide(t, ctx, 101, 201, "completed", 2000)
	if _, err := fixture.pool.Exec(ctx, "UPDATE rides SET completed_at = now() - interval '8 days' WHERE id = $1", old); err != nil {
		t.Fatalf("age ride: %v", err)
	}
	if _, err := fixture.store.CreateLostItemReport(ctx, old, 101, "Bag", windowStart); !errors.Is(err, domain.ErrLostItemNotAllowed) {
		t.Fatalf("old ride error = %v, want not allowed", err)
	}
	assertRowCount(t, ctx, fixture.pool, "SELECT count(*) FROM lost_item_reports WHERE passenger_id = $1", 101, 0)
}
