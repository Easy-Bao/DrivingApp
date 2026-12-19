package app

import (
	"context"
	"errors"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

type lostItemStoreStub struct {
	createdDescription string
	completedAfter     time.Time
	answeredStatus     domain.LostItemStatus
	answeredNote       string
	createCalls        int
	answerCalls        int
}

func (stub *lostItemStoreStub) CreateLostItemReport(
	_ context.Context,
	rideID, passengerID int,
	description string,
	completedAfter time.Time,
) (domain.LostItemReport, error) {
	stub.createCalls++
	stub.createdDescription = description
	stub.completedAfter = completedAfter
	return domain.LostItemReport{RideID: rideID, PassengerID: passengerID, Description: description}, nil
}

func (stub *lostItemStoreStub) LostItemReportForRide(context.Context, int, int) (domain.LostItemReport, error) {
	return domain.LostItemReport{}, domain.ErrLostItemNotFound
}

func (stub *lostItemStoreStub) PendingDriverLostItemReports(context.Context, int) ([]domain.LostItemReport, error) {
	return nil, nil
}

func (stub *lostItemStoreStub) RespondLostItemReport(
	_ context.Context,
	reportID, driverID int,
	status domain.LostItemStatus,
	note string,
) (domain.LostItemReport, error) {
	stub.answerCalls++
	stub.answeredStatus = status
	stub.answeredNote = note
	return domain.LostItemReport{ID: reportID, DriverID: driverID, Status: status, DriverNote: note}, nil
}

func TestReportLostItemTrimsAndAppliesReportWindow(t *testing.T) {
	t.Parallel()
	store := &lostItemStoreStub{}
	service := NewService(Dependencies{LostItems: store})

	before := time.Now()
	report, err := service.ReportLostItem(t.Context(), 7, 3, "  blue backpack  ")
	if err != nil {
		t.Fatalf("ReportLostItem() error = %v", err)
	}
	if report.Description != "blue backpack" || store.createdDescription != "blue backpack" {
		t.Fatalf("description = %q, stored %q", report.Description, store.createdDescription)
	}
	earliest := before.Add(-domain.LostItemReportWindow)
	if store.completedAfter.Before(earliest.Add(-time.Second)) || store.completedAfter.After(time.Now().Add(-domain.LostItemReportWindow)) {
		t.Fatalf("completedAfter = %v, want about %v", store.completedAfter, earliest)
	}
}

func TestReportLostItemRejectsEmptyDescriptionBeforeStore(t *testing.T) {
	t.Parallel()
	store := &lostItemStoreStub{}
	service := NewService(Dependencies{LostItems: store})

	if _, err := service.ReportLostItem(t.Context(), 7, 3, "   "); !errors.Is(err, domain.ErrLostItemInvalid) {
		t.Fatalf("error = %v, want ErrLostItemInvalid", err)
	}
	if store.createCalls != 0 {
		t.Fatalf("store called %d times, want 0", store.createCalls)
	}
}

func TestRespondLostItemMapsAnswerToStatus(t *testing.T) {
	t.Parallel()
	store := &lostItemStoreStub{}
	service := NewService(Dependencies{LostItems: store})

	report, err := service.RespondLostItem(t.Context(), domain.LostItemResponse{
		ReportID: 4, DriverID: 9, Found: true, Note: " at the terminal ",
	})
	if err != nil {
		t.Fatalf("RespondLostItem() error = %v", err)
	}
	if report.Status != domain.LostItemFound || store.answeredNote != "at the terminal" {
		t.Fatalf("status = %q note = %q", report.Status, store.answeredNote)
	}
}

func TestLostItemServiceWithoutStoreFailsClosed(t *testing.T) {
	t.Parallel()
	service := NewService(Dependencies{})
	if _, err := service.ReportLostItem(t.Context(), 1, 2, "phone"); err == nil {
		t.Fatal("ReportLostItem() error = nil, want unavailable")
	}
	if _, err := service.PendingLostItemReports(t.Context(), 2); err == nil {
		t.Fatal("PendingLostItemReports() error = nil, want unavailable")
	}
}
