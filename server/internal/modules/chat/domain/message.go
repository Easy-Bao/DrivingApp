package domain

import (
	"errors"
	"net/url"
)

var (
	ErrForbidden       = errors.New("chat room access denied")
	ErrInvalidRoom     = errors.New("invalid chat room")
	ErrRoomConflict    = errors.New("chat room participants conflict")
	ErrRoomLocked      = errors.New("chat room is closed")
	ErrRideInProgress  = errors.New("chat room cannot close while the ride is in progress")
	ErrRoomUnavailable = errors.New("chat room authorization is unavailable")
	ErrInvalidMessage  = errors.New("invalid chat message")
)

type Message struct {
	ID string
	// ClientMessageID is the sender's own label for a message, so a resend
	// after a lost acknowledgement stores and echoes the original instead of a
	// second copy.
	ClientMessageID string
	ImageKey        string
	Seen            bool
	RoomID          string
	SenderID        string
	Body            string
	CreatedAt       string
}

// UnreadSummary counts messages from the other participant that the reader
// has not read, and when the other participant last wrote.
type UnreadSummary struct {
	Count               int
	LatestPeerMessageAt string
}

func ImagePath(roomID, messageID string) string {
	return "/api/v1/chat/rooms/" + url.PathEscape(roomID) + "/messages/" + url.PathEscape(messageID) + "/image"
}
