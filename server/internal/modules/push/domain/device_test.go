package domain

import (
	"errors"
	"strings"
	"testing"
)

func TestNewDeviceNormalizesInput(t *testing.T) {
	device, err := NewDevice(7, "  token-abc:123  ", " Android ")
	if err != nil {
		t.Fatalf("NewDevice() error = %v", err)
	}
	if device.Token != "token-abc:123" || device.Platform != PlatformAndroid || device.UserID != 7 {
		t.Fatalf("NewDevice() = %+v", device)
	}
}

func TestNewDeviceRejectsInvalidInput(t *testing.T) {
	cases := map[string]struct {
		userID   int
		token    string
		platform string
	}{
		"missing user":     {userID: 0, token: "token", platform: "android"},
		"empty token":      {userID: 1, token: "   ", platform: "android"},
		"inner whitespace": {userID: 1, token: "to ken", platform: "android"},
		"control":          {userID: 1, token: "to\x00ken", platform: "android"},
		"too long":         {userID: 1, token: strings.Repeat("a", MaxTokenLength+1), platform: "android"},
		"unknown platform": {userID: 1, token: "token", platform: "web"},
	}
	for name, input := range cases {
		t.Run(name, func(t *testing.T) {
			if _, err := NewDevice(input.userID, input.token, input.platform); !errors.Is(err, ErrInvalidDevice) {
				t.Fatalf("NewDevice() error = %v, want ErrInvalidDevice", err)
			}
		})
	}
}
