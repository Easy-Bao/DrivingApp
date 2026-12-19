package app

import (
	"context"
	"fmt"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/admin/domain"
)

const ApplicationListLimit = 200

type ApplicationReader interface {
	DriverApplications(ctx context.Context, driverID *int, limit int) ([]domain.DriverApplication, error)
}

type ApplicationService struct {
	reader ApplicationReader
}

func NewApplicationService(reader ApplicationReader) *ApplicationService {
	return &ApplicationService{reader: reader}
}

func (service *ApplicationService) List(ctx context.Context) ([]domain.DriverApplication, bool, error) {
	if service == nil || service.reader == nil {
		return nil, false, fmt.Errorf("list driver applications: %w", errStoreNotConfigured)
	}
	applications, err := service.reader.DriverApplications(ctx, nil, ApplicationListLimit+1)
	if err != nil {
		return nil, false, fmt.Errorf("list driver applications: %w", err)
	}
	items, more := trimPage(applications, ApplicationListLimit)
	return items, more, nil
}

func (service *ApplicationService) Get(ctx context.Context, driverID int) (domain.DriverApplication, error) {
	if service == nil || service.reader == nil {
		return domain.DriverApplication{}, fmt.Errorf("load driver application: %w", errStoreNotConfigured)
	}
	if driverID <= 0 {
		return domain.DriverApplication{}, domain.ErrApplicationNotFound
	}
	applications, err := service.reader.DriverApplications(ctx, &driverID, 1)
	if err != nil {
		return domain.DriverApplication{}, fmt.Errorf("load driver application: %w", err)
	}
	if len(applications) == 0 {
		return domain.DriverApplication{}, domain.ErrApplicationNotFound
	}
	return applications[0], nil
}
