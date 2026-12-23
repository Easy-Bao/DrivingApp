package app

import (
	"strings"
	"testing"

	event "github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

func chatScope() event.Scope {
	return event.Scope{RoomID: "room-70", PassengerID: "3", DriverID: "12"}
}

func sentChat(t *testing.T, notifier *resolvingNotifierStub) (string, string, []int, map[string]string) {
	t.Helper()
	if len(notifier.sent) != 1 {
		t.Fatalf("sent = %d", len(notifier.sent))
	}
	sent := notifier.sent[0]
	return sent.message.Title, sent.message.Body, sent.userIDs, sent.message.Data
}

func TestChatMessageNotifiesTheOtherParticipant(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "12", "text": "  I am\n outside  ",
	}))
	title, body, userIDs, data := sentChat(t, notifier)
	if title != "Your driver" || body != "I am outside" || len(userIDs) != 1 || userIDs[0] != 3 ||
		data["type"] != "chat" || data["room_id"] != "room-70" {
		t.Fatalf("chat = %q %q %v %v", title, body, userIDs, data)
	}
}

func TestChatPhotoTellsTheDriver(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "3", "has_image": true,
	}))
	title, body, userIDs, _ := sentChat(t, notifier)
	if title != "Your passenger" || body != "Sent a photo" || userIDs[0] != 12 {
		t.Fatalf("chat = %q %q %v", title, body, userIDs)
	}
}

func TestChatFromOutsiderIsIgnored(t *testing.T) {
	notifications, notifier, _ := newRealtimeTest()
	notifications.Handle(mustEnvelope(t, event.ChatMessageCreated, chatScope(), map[string]any{
		"room_id": "room-70", "sender_id": "99", "text": "hello",
	}))
	if len(notifier.sent) != 0 {
		t.Fatalf("sent = %d", len(notifier.sent))
	}
}

func TestChatPreviewIsShortened(t *testing.T) {
	preview := chatPreview(strings.Repeat("a", 400))
	if len([]rune(preview)) != _chatPreviewRunes || !strings.HasSuffix(preview, "…") {
		t.Fatalf("preview length = %d", len([]rune(preview)))
	}
}
