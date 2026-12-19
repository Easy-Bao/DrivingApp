package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

const (
	LostItemReportWindow         = 7 * 24 * time.Hour
	maxLostItemDescriptionLength = 500
	maxLostItemDriverNoteLength  = 300
)

var (
	ErrLostItemNotAllowed      = errors.New("lost item report is not available for this ride")
	ErrLostItemInvalid         = errors.New("lost item description is invalid")
	ErrLostItemAlreadyReported = errors.New("lost item was already reported for this ride")
	ErrLostItemNotFound        = errors.New("lost item report not found")
	ErrLostItemAlreadyAnswered = errors.New("lost item report was already answered")
)

type LostItemStatus string

const (
	LostItemPending  LostItemStatus = "pending"
	LostItemFound    LostItemStatus = "found"
	LostItemNotFound LostItemStatus = "not_found"
)

type LostItemReport struct {
	ID          int
	RideID      int
	PassengerID int
	DriverID    int
	Description string
	Status      LostItemStatus
	DriverNote  string
	PickupName  string
	DropoffName string
	CompletedAt string
	CreatedAt   string
	RespondedAt string
}

type LostItemResponse struct {
	ReportID int
	DriverID int
	Found    bool
	Note     string
}

func NormalizeLostItemDescription(description string) (string, error) {
	description = strings.TrimSpace(description)
	if description == "" || utf8.RuneCountInString(description) > maxLostItemDescriptionLength {
		return "", ErrLostItemInvalid
	}
	return description, nil
}

func (response LostItemResponse) Normalize() (LostItemStatus, string, error) {
	note := strings.TrimSpace(response.Note)
	if utf8.RuneCountInString(note) > maxLostItemDriverNoteLength {
		return "", "", ErrLostItemInvalid
	}
	if response.Found {
		return LostItemFound, note, nil
	}
	return LostItemNotFound, note, nil
}

func (status LostItemStatus) PassengerNotice(note string) (string, string) {
	var title, body string
	switch status {
	case LostItemFound:
		title = "Your driver found your item"
		body = "Your driver confirmed they have your item."
	default:
		title = "Your item was not found"
		body = "Your driver checked the vehicle and could not find your item."
	}
	if note = strings.TrimSpace(note); note != "" {
		body += " Driver note: " + note
	}
	return title, body
}
