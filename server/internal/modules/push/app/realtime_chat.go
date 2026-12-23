package app

import (
	"encoding/json"
	"strconv"
	"strings"
	"time"
	"unicode/utf8"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_chatTTL          = time.Hour
	_chatPreviewRunes = 160
)

type chatPayload struct {
	RoomID   string `json:"room_id"`
	SenderID string `json:"sender_id"`
	Text     string `json:"text"`
	HasImage bool   `json:"has_image"`
}

func (notifications *RealtimeNotifications) chatMessage(envelope event.Envelope) {
	var payload chatPayload
	if json.Unmarshal(envelope.Payload, &payload) != nil || payload.RoomID == "" {
		return
	}
	passengerID, _ := strconv.Atoi(envelope.Scope.PassengerID)
	driverID, _ := strconv.Atoi(envelope.Scope.DriverID)
	senderID, err := strconv.Atoi(payload.SenderID)
	if err != nil || passengerID <= 0 || driverID <= 0 {
		return
	}
	recipientID := 0
	title := ""
	switch senderID {
	case passengerID:
		recipientID, title = driverID, "Your passenger"
	case driverID:
		recipientID, title = passengerID, "Your driver"
	default:
		return
	}
	body := chatPreview(payload.Text)
	if body == "" && payload.HasImage {
		body = "Sent a photo"
	}
	if body == "" {
		return
	}
	message := domain.Message{
		Title:   title,
		Body:    body,
		Channel: domain.ChannelMessages,
		Tag:     "chat-" + payload.RoomID,
		TTL:     _chatTTL,
		Data: map[string]string{
			"type":    "chat",
			"room_id": payload.RoomID,
		},
	}
	if envelope.Scope.RideID != "" {
		message.Data["ride_id"] = envelope.Scope.RideID
	}
	notifications.notifier.Notify(message, recipientID)
}

func chatPreview(text string) string {
	text = strings.Join(strings.Fields(text), " ")
	if utf8.RuneCountInString(text) <= _chatPreviewRunes {
		return text
	}
	runes := []rune(text)
	return strings.TrimSpace(string(runes[:_chatPreviewRunes-1])) + "…"
}
