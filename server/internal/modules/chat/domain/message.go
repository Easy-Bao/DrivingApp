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
	ID        string
	ImageKey  string
	Seen      bool
	RoomID    string
	SenderID  string
	Body      string
	CreatedAt string
}

// ImagePath is where participants fetch a message's picture. Clients get this
// path, never the storage key behind it.
func ImagePath(roomID, messageID string) string {
	return "/api/v1/chat/rooms/" + url.PathEscape(roomID) + "/messages/" + url.PathEscape(messageID) + "/image"
}
