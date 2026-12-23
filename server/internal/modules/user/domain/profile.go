package domain

import (
	"errors"
	"strings"
	"time"
)

var ErrDriverVehicleChangeWhileOnline = errors.New(
	"driver vehicle identity cannot change while online",
)

var ErrDriverDetailsLocked = errors.New("verified driver details cannot change")

const DriverDetailsLockedMessage = "Your account is verified, so these details can no longer be changed."

var ErrInvalidDriverName = errors.New("driver name is not a full name")

var ErrDriverAvailabilityBlocked = errors.New(
	"driver cannot go offline with an active ride",
)

var (
	ErrDriverPhotoRequired     = errors.New("driver needs a face photo to go online")
	ErrDriverDocumentsRequired = errors.New("driver needs every required document to go online")
	ErrDriverDocumentsInReview = errors.New("driver documents are still under review")
)

const (
	DriverPhotoRequiredCode        = "profile_photo_required"
	DriverPhotoRequiredMessage     = "Add your profile photo to go online."
	DriverDocumentsRequiredCode    = "driver_documents_required"
	DriverDocumentsRequiredMessage = "Upload your missing documents to go online."
	DriverDocumentsInReviewCode    = "driver_documents_in_review"
	DriverDocumentsInReviewMessage = "Your documents are under review. You can go online once they are approved."

	DocumentsLapsedTitle = "You are offline"
	DocumentsLapsedBody  = "Update your documents to take rides again."
)

var ErrProfileNotFound = errors.New("profile not found")

var ErrInvalidRole = errors.New("unsupported profile role")

var ErrEmailChangeNotAllowed = errors.New("email cannot be changed via profile update")

var ErrPhoneChangeNotAllowed = errors.New("phone cannot be changed via profile update")

type ProfilePatch struct {
	Name        *string
	Email       *string
	Phone       *string
	Address     *string
	Gender      *string
	VehicleType *string
	PlateNumber *string
}

func ApplyProfilePatch(current Profile, patch ProfilePatch) (Profile, error) {
	if patch.Email != nil && !strings.EqualFold(strings.TrimSpace(*patch.Email), strings.TrimSpace(current.Email)) {
		return Profile{}, ErrEmailChangeNotAllowed
	}
	if patch.Phone != nil && strings.TrimSpace(*patch.Phone) != strings.TrimSpace(current.Phone) {
		return Profile{}, ErrPhoneChangeNotAllowed
	}
	if patch.Name != nil {
		current.Name = *patch.Name
	}
	if patch.Address != nil {
		current.Address = *patch.Address
	}
	if patch.Gender != nil {
		current.Gender = *patch.Gender
	}
	if patch.VehicleType != nil {
		current.VehicleType = *patch.VehicleType
	}
	if patch.PlateNumber != nil {
		current.PlateNumber = *patch.PlateNumber
	}
	return current, nil
}

type Profile struct {
	ID        int
	UserID    int
	Role      string
	Name      string
	Phone     string
	Email     string
	Address   string
	Gender    string
	AvatarURL string

	VehicleType      string
	PlateNumber      string
	Rating           float64
	IsOnline         bool
	OnlineLastSeenAt *time.Time
}
