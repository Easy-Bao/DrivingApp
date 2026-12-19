package app

import (
	"context"
	"errors"
	"fmt"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/ride/domain"
)

var errLostItemPersistenceUnavailable = errors.New("lost item persistence is unavailable")

func (service *Service) ReportLostItem(
	ctx context.Context,
	rideID, passengerID int,
	description string,
) (domain.LostItemReport, error) {
	if service == nil || service.lostItems == nil {
		return domain.LostItemReport{}, errLostItemPersistenceUnavailable
	}
	description, err := domain.NormalizeLostItemDescription(description)
	if err != nil {
		return domain.LostItemReport{}, err
	}
	completedAfter := time.Now().Add(-domain.LostItemReportWindow)
	report, err := service.lostItems.CreateLostItemReport(ctx, rideID, passengerID, description, completedAfter)
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("report lost item: %w", err)
	}
	return report, nil
}

func (service *Service) LostItemReport(ctx context.Context, rideID, userID int) (domain.LostItemReport, error) {
	if service == nil || service.lostItems == nil {
		return domain.LostItemReport{}, errLostItemPersistenceUnavailable
	}
	report, err := service.lostItems.LostItemReportForRide(ctx, rideID, userID)
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("get lost item report: %w", err)
	}
	return report, nil
}

func (service *Service) PendingLostItemReports(ctx context.Context, driverID int) ([]domain.LostItemReport, error) {
	if service == nil || service.lostItems == nil {
		return nil, errLostItemPersistenceUnavailable
	}
	reports, err := service.lostItems.PendingDriverLostItemReports(ctx, driverID)
	if err != nil {
		return nil, fmt.Errorf("list pending lost item reports: %w", err)
	}
	return reports, nil
}

func (service *Service) RespondLostItem(
	ctx context.Context,
	response domain.LostItemResponse,
) (domain.LostItemReport, error) {
	if service == nil || service.lostItems == nil {
		return domain.LostItemReport{}, errLostItemPersistenceUnavailable
	}
	status, note, err := response.Normalize()
	if err != nil {
		return domain.LostItemReport{}, err
	}
	report, err := service.lostItems.RespondLostItemReport(ctx, response.ReportID, response.DriverID, status, note)
	if err != nil {
		return domain.LostItemReport{}, fmt.Errorf("respond to lost item report: %w", err)
	}
	return report, nil
}
