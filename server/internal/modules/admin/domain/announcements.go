package domain

import (
	"errors"
	"strings"
	"time"
	"unicode/utf8"
)

type AnnouncementAudience string

const (
	AnnouncementDrivers  AnnouncementAudience = "drivers"
	AnnouncementRiders   AnnouncementAudience = "riders"
	AnnouncementEveryone AnnouncementAudience = "everyone"
)

const (
	MaxAnnouncementTitleLength = 80
	MaxAnnouncementBodyLength  = 500
)

var (
	ErrAnnouncementAudience     = errors.New("announcement audience must be drivers, riders or everyone")
	ErrAnnouncementTitle        = errors.New("announcement title must be 1 to 80 characters")
	ErrAnnouncementBody         = errors.New("announcement message must be 1 to 500 characters")
	ErrAnnouncementNoRecipients = errors.New("no active account matches the announcement audience")
)

// Roles lists the account roles that receive an announcement for this audience.
func (audience AnnouncementAudience) Roles() []string {
	switch audience {
	case AnnouncementDrivers:
		return []string{"driver"}
	case AnnouncementRiders:
		return []string{"passenger"}
	case AnnouncementEveryone:
		return []string{"driver", "passenger"}
	default:
		return nil
	}
}

type AnnouncementDraft struct {
	Audience AnnouncementAudience
	Title    string
	Body     string
}

func NewAnnouncementDraft(rawAudience, rawTitle, rawBody string) (AnnouncementDraft, error) {
	audience := AnnouncementAudience(strings.TrimSpace(rawAudience))
	if audience.Roles() == nil {
		return AnnouncementDraft{}, ErrAnnouncementAudience
	}
	title := strings.Join(strings.Fields(rawTitle), " ")
	if title == "" || utf8.RuneCountInString(title) > MaxAnnouncementTitleLength {
		return AnnouncementDraft{}, ErrAnnouncementTitle
	}
	body := strings.TrimSpace(rawBody)
	if body == "" || utf8.RuneCountInString(body) > MaxAnnouncementBodyLength {
		return AnnouncementDraft{}, ErrAnnouncementBody
	}
	return AnnouncementDraft{Audience: audience, Title: title, Body: body}, nil
}

type Announcement struct {
	ID             int
	Audience       AnnouncementAudience
	Title          string
	Body           string
	RecipientCount int
	SentByName     string
	CreatedAt      time.Time
}
