package app

import (
	"context"
	"errors"
	"strings"
	"testing"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

func (stub *poolDirectoryStub) SenderName(_ context.Context, userID int) (string, error) {
	if stub.names == nil {
		return "", errors.New("not found")
	}
	return stub.names[userID], nil
}

func chatScope() event.Scope {
	return event.Scope{RoomID: "room-70", PassengerID: "3", DriverID: "12"}
}

func preparedChat(t *testing.T, notifier *resolvingNotifierStub) (string, string, []int, map[string]string) {
	t.Helper()
	if len(notifier.prepared) != 1 {
		t.Fatalf("prepared = %d", len(notifier.prepared))
	}
	message, userIDs, err := notifier.prepared[0](context.Background())
	if err != nil {
		t.Fatalf("prepare() error = %v", err)
	}
	return message.Title, message.Body, userIDs, message.Data
}

func TestChatMessageNotifiesTheOtherParticipantByName(t *testing.T) {
	notifications, notifier, drivers := newRealtimeTest()
	drivers.names = map[int]string{12: " Juan "}
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "12", "text": "  I am\n outside  ",
	}))
	title, body, userIDs, data := preparedChat(t, notifier)
	if title != "Juan" || body != "I am outside" || len(userIDs) != 1 || userIDs[0] != 3 ||
		data["type"] != "chat" || data["room_id"] != "room-70" {
		t.Fatalf("chat = %q %q %v %v", title, body, userIDs, data)
	}
}

func TestChatPhotoUsesFallbackTitleWhenNameIsUnknown(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "3", "has_image": true,
	}))
	title, body, userIDs, _ := preparedChat(t, notifier)
	if title != "Your passenger" || body != "Sent a photo" || userIDs[0] != 12 {
		t.Fatalf("chat = %q %q %v", title, body, userIDs)
	}
}

func TestChatFromOutsiderIsIgnored(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "99", "text": "hello",
	}))
	if len(notifier.prepared) != 0 {
		t.Fatalf("prepared = %d", len(notifier.prepared))
	}
}

func TestChatPreviewIsShortened(t *testing.T) {
	preview := chatPreview(strings.Repeat("a", 400))
	if len([]rune(preview)) != _chatPreviewRunes || !strings.HasSuffix(preview, "…") {
		t.Fatalf("preview length = %d", len([]rune(preview)))
	}
}
