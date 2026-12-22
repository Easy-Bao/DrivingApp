package domain

import (
	"errors"
	"slices"
	"strings"
	"testing"
)

func TestNewAnnouncementDraft(t *testing.T) {
	draft, err := NewAnnouncementDraft(" drivers ", "  Pilot   starts Monday ", "\n Please update the app before 8 AM. \n")
	if err != nil {
		t.Fatalf("NewAnnouncementDraft() error = %v", err)
	}
	if draft.Audience != AnnouncementDrivers || draft.Title != "Pilot starts Monday" || draft.Body != "Please update the app before 8 AM." {
		t.Fatalf("draft = %+v", draft)
	}

	for name, test := range map[string]struct {
		audience, title, body string
		want                  error
	}{
		"unknown audience": {"admins", "Title", "Body", ErrAnnouncementAudience},
		"empty title":      {"riders", "   ", "Body", ErrAnnouncementTitle},
		"long title":       {"riders", strings.Repeat("é", MaxAnnouncementTitleLength+1), "Body", ErrAnnouncementTitle},
		"empty body":       {"everyone", "Title", " \n ", ErrAnnouncementBody},
		"long body":        {"everyone", "Title", strings.Repeat("a", MaxAnnouncementBodyLength+1), ErrAnnouncementBody},
	} {
		if _, err := NewAnnouncementDraft(test.audience, test.title, test.body); !errors.Is(err, test.want) {
			t.Errorf("%s: error = %v, want %v", name, err, test.want)
		}
	}
	if _, err := NewAnnouncementDraft("riders", strings.Repeat("é", MaxAnnouncementTitleLength), "ok"); err != nil {
		t.Fatalf("a title of exactly %d characters must pass: %v", MaxAnnouncementTitleLength, err)
	}
}

func TestAnnouncementAudienceRoles(t *testing.T) {
	if got := AnnouncementDrivers.Roles(); !slices.Equal(got, []string{"driver"}) {
		t.Fatalf("drivers roles = %v", got)
	}
	if got := AnnouncementRiders.Roles(); !slices.Equal(got, []string{"passenger"}) {
		t.Fatalf("riders roles = %v", got)
	}
	if got := AnnouncementEveryone.Roles(); !slices.Equal(got, []string{"driver", "passenger"}) {
		t.Fatalf("everyone roles = %v", got)
	}
	if got := AnnouncementAudience("admin").Roles(); got != nil {
		t.Fatalf("unknown audience roles = %v, want nil so admins never receive announcements", got)
	}
}
