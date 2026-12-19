package domain

import (
	"errors"
	"strings"
	"testing"
)

func TestNormalizeLostItemDescription(t *testing.T) {
	t.Parallel()
	tests := []struct {
		name    string
		input   string
		want    string
		wantErr bool
	}{
		{name: "trims", input: "  black umbrella  ", want: "black umbrella"},
		{name: "empty", input: "   ", wantErr: true},
		{name: "limit", input: strings.Repeat("a", 500), want: strings.Repeat("a", 500)},
		{name: "too long", input: strings.Repeat("a", 501), wantErr: true},
	}
	for _, test := range tests {
		t.Run(test.name, func(t *testing.T) {
			t.Parallel()
			got, err := NormalizeLostItemDescription(test.input)
			if test.wantErr {
				if !errors.Is(err, ErrLostItemInvalid) {
					t.Fatalf("error = %v, want ErrLostItemInvalid", err)
				}
				return
			}
			if err != nil || got != test.want {
				t.Fatalf("NormalizeLostItemDescription() = %q, %v; want %q", got, err, test.want)
			}
		})
	}
}

func TestLostItemResponseNormalize(t *testing.T) {
	t.Parallel()
	status, note, err := LostItemResponse{Found: true, Note: "  at the terminal  "}.Normalize()
	if err != nil || status != LostItemFound || note != "at the terminal" {
		t.Fatalf("Normalize() = %q, %q, %v", status, note, err)
	}
	status, _, err = LostItemResponse{}.Normalize()
	if err != nil || status != LostItemNotFound {
		t.Fatalf("Normalize() = %q, %v; want not_found", status, err)
	}
	if _, _, err := (LostItemResponse{Note: strings.Repeat("a", 301)}).Normalize(); !errors.Is(err, ErrLostItemInvalid) {
		t.Fatalf("long note error = %v, want ErrLostItemInvalid", err)
	}
}

func TestLostItemPassengerNotice(t *testing.T) {
	t.Parallel()
	title, body := LostItemFound.PassengerNotice("Meet at the terminal")
	if title != "Your driver found your item" || !strings.HasSuffix(body, "Driver note: Meet at the terminal") {
		t.Fatalf("found notice = %q, %q", title, body)
	}
	title, body = LostItemNotFound.PassengerNotice("")
	if title != "Your item was not found" || strings.Contains(body, "Driver note") {
		t.Fatalf("not found notice = %q, %q", title, body)
	}
}
