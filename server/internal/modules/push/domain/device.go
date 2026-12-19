package domain

import (
	"errors"
	"strings"
	"unicode"
)

type Platform string

const (
	PlatformAndroid Platform = "android"
	PlatformIOS     Platform = "ios"
)

const (
	MaxTokenLength    = 4096
	MaxDevicesPerUser = 5
)

var ErrInvalidDevice = errors.New("invalid push device")

type Device struct {
	UserID   int
	Token    string
	Platform Platform
}

func NewDevice(userID int, token, platform string) (Device, error) {
	if userID <= 0 {
		return Device{}, ErrInvalidDevice
	}
	normalizedToken, err := NormalizeToken(token)
	if err != nil {
		return Device{}, err
	}
	normalizedPlatform := Platform(strings.ToLower(strings.TrimSpace(platform)))
	if normalizedPlatform != PlatformAndroid && normalizedPlatform != PlatformIOS {
		return Device{}, ErrInvalidDevice
	}
	return Device{UserID: userID, Token: normalizedToken, Platform: normalizedPlatform}, nil
}

func NormalizeToken(token string) (string, error) {
	token = strings.TrimSpace(token)
	if token == "" || len(token) > MaxTokenLength {
		return "", ErrInvalidDevice
	}
	for _, character := range token {
		if unicode.IsSpace(character) || unicode.IsControl(character) || character > unicode.MaxASCII {
			return "", ErrInvalidDevice
		}
	}
	return token, nil
}
