package domain

import "time"

type InboxNotification struct {
	ID        int
	UserID    int
	Type      string
	Title     string
	Body      string
	CreatedAt time.Time
}
