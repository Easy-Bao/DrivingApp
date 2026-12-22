package app

import (
	"fmt"
	"strings"
	"time"
)

var _defaultReportingLocation = time.FixedZone("Asia/Manila", 8*60*60)

func LoadReportingLocation(name string) (*time.Location, error) {
	name = strings.TrimSpace(name)
	if name == "" || name == "Asia/Manila" {
		return _defaultReportingLocation, nil
	}
	location, err := time.LoadLocation(name)
	if err != nil {
		return nil, fmt.Errorf("load reporting timezone %q: %w", name, err)
	}
	return location, nil
}

func (service *Service) WithReportingLocation(location *time.Location) *Service {
	if location != nil {
		service.reportingLocation = location
	}
	return service
}

func (service *Service) reportingLocationOrDefault() *time.Location {
	if service != nil && service.reportingLocation != nil {
		return service.reportingLocation
	}
	return _defaultReportingLocation
}

func (service *Service) reportingDayBounds(now time.Time) (time.Time, time.Time) {
	location := service.reportingLocationOrDefault()
	localNow := now.In(location)
	start := time.Date(localNow.Year(), localNow.Month(), localNow.Day(), 0, 0, 0, 0, location)
	return start.UTC(), start.AddDate(0, 0, 1).UTC()
}

// reportingWeekBounds computes Monday-to-Monday bounds in the reporting time zone, then returns them in UTC.
func (service *Service) reportingWeekBounds(now time.Time) (time.Time, time.Time) {
	location := service.reportingLocationOrDefault()
	localNow := now.In(location)
	dayStart := time.Date(localNow.Year(), localNow.Month(), localNow.Day(), 0, 0, 0, 0, location)
	weekStart := dayStart.AddDate(0, 0, -(int(dayStart.Weekday())+6)%7)
	return weekStart.UTC(), weekStart.AddDate(0, 0, 7).UTC()
}
