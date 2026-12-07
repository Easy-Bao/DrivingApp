package app_test

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"image"
	"image/png"
	"slices"
	"testing"
	"time"

	application "github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

type chatHistory struct {
	messages    []domain.Message
	passengerID string
	driverID    string
	locked      bool
}

func newChatService(history application.RoomStore) *application.Service {
	return application.NewService(application.Dependencies{History: history}).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: "assigned",
			},
			found: true,
		})
}

type chatAssignmentLookup struct {
	assignment application.RideAssignment
	found      bool
}

func (lookup chatAssignmentLookup) ForRide(context.Context, string) (application.RideAssignment, bool, error) {
	return lookup.assignment, lookup.found, nil
}

func (history *chatHistory) CreateRoom(
	_ context.Context,
	_ string,
	passengerID string,
	driverID string,
) error {
	history.passengerID = passengerID
	history.driverID = driverID
	return nil
}
func (history *chatHistory) Append(_ context.Context, message domain.Message) error {
	history.messages = append(history.messages, message)
	return nil
}
func (history *chatHistory) AppendWithParticipants(_ context.Context, message domain.Message) (string, string, error) {
	if history.locked {
		return "", "", domain.ErrRoomLocked
	}
	history.messages = append(history.messages, message)
	return history.passengerID, history.driverID, nil
}
func (history *chatHistory) Messages(context.Context, string) ([]domain.Message, error) {
	return history.messages, nil
}
func (history *chatHistory) FindMessage(_ context.Context, _, messageID string) (domain.Message, bool, error) {
	for _, message := range history.messages {
		if message.ID == messageID {
			return message, true, nil
		}
	}
	return domain.Message{}, false, nil
}
func (history *chatHistory) Resolve(context.Context, string) error {
	history.locked = true
	return nil
}
func (history *chatHistory) RoomParticipants(context.Context, string) (string, string, error) {
	return history.passengerID, history.driverID, nil
}
func (history *chatHistory) IsMember(context.Context, string, string) (bool, error) {
	return true, nil
}
func (history *chatHistory) IsLocked(context.Context, string) (bool, error) {
	return history.locked, nil
}

func TestChatCreateRoomDoesNotReplaceParticipants(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1"}
	service := newChatService(history).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID: "ride-1", PassengerID: "passenger-1", DriverID: "driver-1", Status: "assigned",
			},
			found: true,
		})

	if err := service.OpenRideRoom(
		context.Background(),
		"ride-1",
		"passenger-2",
	); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("create room error = %v, want %v", err, domain.ErrForbidden)
	}
	if history.passengerID != "passenger-1" || history.driverID != "driver-1" {
		t.Fatalf("room participants changed to %q/%q", history.passengerID, history.driverID)
	}
}

func TestChatCreateRoomRequiresTheAssignedRideParticipants(t *testing.T) {
	history := &chatHistory{}
	service := newChatService(history).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID:      "ride-1",
				PassengerID: "passenger-1",
				DriverID:    "driver-1",
				Status:      "assigned",
				ContactOpen: true,
			},
			found: true,
		})

	if err := service.OpenRideRoom(
		context.Background(),
		"ride-1",
		"driver-2",
	); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("create room error = %v, want %v", err, domain.ErrForbidden)
	}
	if err := service.OpenRideRoom(
		context.Background(),
		"ride-1",
		"passenger-1",
	); err != nil {
		t.Fatalf("assigned participants could not create room: %v", err)
	}
}

func TestChatCreateRoomUsesAuthoritativeParticipants(t *testing.T) {
	history := &chatHistory{}
	service := newChatService(history).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID:      "ride-1",
				PassengerID: "passenger-1",
				DriverID:    "driver-1",
				Status:      "completed",
				ContactOpen: true,
			},
			found: true,
		})

	if err := service.OpenRideRoom(
		context.Background(),
		"ride-1",
		"driver-1",
	); err != nil {
		t.Fatalf("authoritative participant could not create room: %v", err)
	}
	if history.passengerID != "passenger-1" || history.driverID != "driver-1" {
		t.Fatalf("created room participants = %q/%q", history.passengerID, history.driverID)
	}
}

func TestChatRelayRejectsResolvedRoom(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1", locked: true}
	service := newChatService(history)

	err := service.Relay(context.Background(), domain.Message{
		RoomID:   "ride-1",
		SenderID: "8",
		Body:     "This message must not be stored.",
	})
	if !errors.Is(err, domain.ErrRoomLocked) {
		t.Fatalf("relay error = %v, want %v", err, domain.ErrRoomLocked)
	}
	if len(history.messages) != 0 {
		t.Fatalf("resolved room stored %d messages", len(history.messages))
	}
}

type chatEventPublisher struct {
	events []event.Envelope
}

func (publisher *chatEventPublisher) Publish(_ context.Context, envelope event.Envelope) error {
	publisher.events = append(publisher.events, envelope)
	return nil
}

func TestChatRelayPersistsBeforeBroadcasting(t *testing.T) {
	history := &chatHistory{}
	service := newChatService(history)

	if err := service.Relay(
		context.Background(),
		domain.Message{RoomID: "ride-1", SenderID: "7", Body: "   "},
	); !errors.Is(err, domain.ErrInvalidMessage) {
		t.Fatalf("whitespace message error = %v, want %v", err, domain.ErrInvalidMessage)
	}
	err := service.Relay(
		context.Background(),
		domain.Message{RoomID: "ride-1", SenderID: "7", Body: "hello"},
	)
	if err != nil {
		t.Fatal(err)
	}
	if len(history.messages) != 1 || history.messages[0].Body != "hello" || history.messages[0].CreatedAt == "" {
		t.Fatalf("persisted messages = %#v", history.messages)
	}
}

func TestChatRelayStoresTimesAtDatabasePrecision(t *testing.T) {
	history := &chatHistory{}
	service := newChatService(history)
	err := service.Relay(context.Background(), domain.Message{
		RoomID:    "ride-1",
		SenderID:  "7",
		Body:      "hello",
		CreatedAt: "2026-10-23T00:00:00.123456789+08:00",
	})
	if err != nil {
		t.Fatal(err)
	}
	if got := history.messages[0].CreatedAt; got != "2026-10-22T16:00:00.123456Z" {
		t.Fatalf("stored created_at = %q, want UTC microseconds", got)
	}
}

func TestChatRelayPublishesPassengerScopedNotification(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1"}
	events := &chatEventPublisher{}
	service := newChatService(history).
		WithEventPublisher(events).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID: "ride-1", PassengerID: "passenger-1", DriverID: "driver-1", Status: "assigned",
			},
			found: true,
		})

	if err := service.Relay(context.Background(), domain.Message{
		RoomID:    "ride-1",
		SenderID:  "driver-1",
		Body:      "I am at the pickup point.",
		CreatedAt: "2026-08-20T08:00:00Z",
	}); err != nil {
		t.Fatal(err)
	}
	if len(events.events) != 1 {
		t.Fatalf("published events = %d, want 1", len(events.events))
	}
	envelope := events.events[0]
	if envelope.Type != event.ChatMessageCreated || envelope.Scope.PassengerID != "passenger-1" {
		t.Fatalf("event routing = %#v, want chat notification for passenger-1", envelope)
	}
	var payload map[string]any
	if err := json.Unmarshal(envelope.Payload, &payload); err != nil {
		t.Fatal(err)
	}
	if payload["sender_id"] != "driver-1" || payload["text"] != "I am at the pickup point." ||
		payload["has_image"] != false {
		t.Fatalf("event payload = %#v", payload)
	}
	if _, leaked := payload["image_key"]; leaked {
		t.Fatalf("event payload carries the image storage key: %#v", payload)
	}
}

func TestChatRelayRejectsMessagesAfterTheRideContactWindowCloses(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1"}
	service := newChatService(history).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID: "ride-1", PassengerID: "passenger-1", DriverID: "driver-1", Status: "completed",
			},
			found: true,
		})

	err := service.Relay(context.Background(), domain.Message{
		RoomID:   "ride-1",
		SenderID: "driver-1",
		Body:     "This message is outside the contact window.",
	})
	if !errors.Is(err, domain.ErrRoomLocked) {
		t.Fatalf("relay error = %v, want %v", err, domain.ErrRoomLocked)
	}
	if len(history.messages) != 0 {
		t.Fatalf("closed room stored %d messages", len(history.messages))
	}
}

func TestChatTypingPublishesAnAuthorizedRoomEvent(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1"}
	publisher := &chatEventPublisher{}
	service := newChatService(history).
		WithEventPublisher(publisher).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID:      "ride-1",
				PassengerID: "passenger-1",
				DriverID:    "driver-1",
				Status:      "assigned",
				ContactOpen: true,
			},
			found: true,
		})

	if err := service.PublishTyping(context.Background(), "ride-1", "driver-1", true); err != nil {
		t.Fatalf("PublishTyping() error = %v", err)
	}
	if len(publisher.events) != 1 {
		t.Fatalf("published events = %d, want 1", len(publisher.events))
	}
	envelope := publisher.events[0]
	if envelope.Type != event.ChatTypingChanged || envelope.Scope != (event.Scope{RoomID: "ride-1"}) {
		t.Fatalf("typing event route = %#v", envelope)
	}
	var payload map[string]any
	if err := json.Unmarshal(envelope.Payload, &payload); err != nil {
		t.Fatalf("decode typing payload: %v", err)
	}
	if payload["sender_id"] != "driver-1" || payload["is_typing"] != true {
		t.Fatalf("typing payload = %#v", payload)
	}
}

func TestChatTypingRejectsAnUnassignedSender(t *testing.T) {
	history := &chatHistory{passengerID: "passenger-1", driverID: "driver-1"}
	service := newChatService(history).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID:      "ride-1",
				PassengerID: "passenger-1",
				DriverID:    "driver-1",
				Status:      "assigned",
				ContactOpen: true,
			},
			found: true,
		})

	err := service.PublishTyping(context.Background(), "ride-1", "other-user", true)
	if !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("PublishTyping() error = %v, want %v", err, domain.ErrForbidden)
	}
}

func TestChatMessagesReturnsACopy(t *testing.T) {
	history := &chatHistory{messages: []domain.Message{{RoomID: "ride-1", Body: "original"}}}
	service := newChatService(history)

	messages, err := service.Messages(context.Background(), "ride-1")
	if err != nil {
		t.Fatalf("Messages() error = %v", err)
	}
	messages[0].Body = "mutated"
	if history.messages[0].Body != "original" {
		t.Fatalf("history was mutated through returned messages: %#v", history.messages)
	}
}

func (*chatHistory) MarkRead(context.Context, string, string, string) error { return nil }

func TestClosedConversationRetainsParticipantHistory(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8", locked: true, messages: []domain.Message{{ID: "old", Body: "previous conversation"}}}
	service := newChatService(history).WithRideAssignmentLookup(chatAssignmentLookup{assignment: application.RideAssignment{RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: "completed"}, found: true})
	for _, userID := range []string{"7", "8"} {
		messages, err := service.MessagesForUser(context.Background(), "ride-1", userID)
		if err != nil || len(messages) != 1 || messages[0].ID != "old" {
			t.Fatalf("history for %s = %v, %v", userID, messages, err)
		}
		err = service.Relay(context.Background(), domain.Message{RoomID: "ride-1", SenderID: userID, Body: "new"})
		if !errors.Is(err, domain.ErrRoomLocked) {
			t.Fatalf("closed room accepted send: %v", err)
		}
	}
	if _, err := service.MessagesForUser(context.Background(), "ride-1", "outsider"); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider history: %v", err)
	}
}

func TestReadReceiptRequiresAPeerMessageAndPublishesItsTimestamp(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8", messages: []domain.Message{{ID: "peer", SenderID: "8", CreatedAt: "2026-10-23T02:00:00.123456789Z"}, {ID: "own", SenderID: "7", CreatedAt: "2026-10-23T02:01:00Z"}}}
	publisher := &chatEventPublisher{}
	service := newChatService(history).WithEventPublisher(publisher)
	for _, id := range []string{"missing", "own"} {
		if err := service.MarkRead(context.Background(), "ride-1", "7", id); !errors.Is(err, domain.ErrInvalidMessage) {
			t.Fatalf("invalid receipt %s: %v", id, err)
		}
	}
	if err := service.MarkRead(context.Background(), "ride-1", "outsider", "peer"); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider receipt: %v", err)
	}
	if err := service.MarkRead(context.Background(), "ride-1", "7", "peer"); err != nil {
		t.Fatal(err)
	}
	if len(publisher.events) != 1 || publisher.events[0].Type != event.ChatMessagesRead {
		t.Fatalf("receipt events = %v", publisher.events)
	}
	wantTopics := []string{"room:ride-1", "driver:8", "passenger:7"}
	if got := publisher.events[0].Topics(); !slices.Equal(got, wantTopics) {
		t.Fatalf("receipt topics = %v, want %v", got, wantTopics)
	}
	var payload map[string]any
	if err := json.Unmarshal(publisher.events[0].Payload, &payload); err != nil {
		t.Fatal(err)
	}
	if payload["sender_id"] != "7" || payload["read_through"] != "2026-10-23T02:00:00.123456789Z" {
		t.Fatalf("receipt payload = %v", payload)
	}
}

func TestReadReceiptOmitsDirectDeliveryToAnUnassignedDriver(t *testing.T) {
	history := &chatHistory{
		passengerID: "7",
		driverID:    "previous-driver",
		messages: []domain.Message{{
			ID: "peer", SenderID: "previous-driver", CreatedAt: "2026-10-23T02:00:00Z",
		}},
	}
	publisher := &chatEventPublisher{}
	service := newChatService(history).WithEventPublisher(publisher)
	if err := service.MarkRead(t.Context(), "ride-1", "7", "peer"); err != nil {
		t.Fatal(err)
	}
	if len(publisher.events) != 1 {
		t.Fatalf("receipt events = %v", publisher.events)
	}
	wantTopics := []string{"room:ride-1", "passenger:7"}
	if got := publisher.events[0].Topics(); !slices.Equal(got, wantTopics) {
		t.Fatalf("receipt topics = %v, want %v", got, wantTopics)
	}
}

type pictureStore struct {
	content    []byte
	storeCalls int
	deleted    bool
	onStore    func()
}

func (store *pictureStore) Store(_ context.Context, content []byte) (string, error) {
	store.storeCalls++
	store.content = bytes.Clone(content)
	if store.onStore != nil {
		store.onStore()
	}
	return "private-picture", nil
}
func (store *pictureStore) Read(context.Context, string, int64) ([]byte, error) {
	return bytes.Clone(store.content), nil
}
func (store *pictureStore) Delete(context.Context, string) error { store.deleted = true; return nil }

func TestPicturesUsePrivateStorageAndRoomAuthorization(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	pictures := &pictureStore{}
	service := application.NewService(application.Dependencies{History: history, Images: pictures}).WithRideAssignmentLookup(chatAssignmentLookup{assignment: application.RideAssignment{RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: "assigned"}, found: true})
	var picture bytes.Buffer
	if err := png.Encode(&picture, image.NewRGBA(image.Rect(0, 0, 2, 2))); err != nil {
		t.Fatal(err)
	}
	if _, err := service.SendImage(context.Background(), "ride-1", "7", "", []byte("not an image")); !errors.Is(err, domain.ErrInvalidMessage) {
		t.Fatalf("invalid image: %v", err)
	}
	if _, err := service.SendImage(context.Background(), "ride-1", "outsider", "", picture.Bytes()); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider image: %v", err)
	}
	message, err := service.SendImage(context.Background(), "ride-1", "7", "", picture.Bytes())
	if err != nil || message.ID == "" || message.ImageKey == "" {
		t.Fatalf("send picture = %#v, %v", message, err)
	}
	content, contentType, err := service.Image(context.Background(), "ride-1", "8", message.ID)
	if err != nil || contentType != "image/png" || !bytes.Equal(content, picture.Bytes()) {
		t.Fatalf("picture read = %s, %v", contentType, err)
	}
	if _, _, err := service.Image(context.Background(), "ride-1", "outsider", message.ID); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider picture read: %v", err)
	}
	history.locked = true
	storesBeforeLocked := pictures.storeCalls
	if _, err := service.SendImage(context.Background(), "ride-1", "7", "", picture.Bytes()); !errors.Is(err, domain.ErrRoomLocked) {
		t.Fatalf("already-locked picture upload error = %v, want %v", err, domain.ErrRoomLocked)
	}
	if pictures.storeCalls != storesBeforeLocked || pictures.deleted {
		t.Fatalf("already-locked room touched object storage: storeCalls=%d (was %d), deleted=%v", pictures.storeCalls, storesBeforeLocked, pictures.deleted)
	}
	history.locked = false
	pictures.onStore = func() { history.locked = true }
	if _, err := service.SendImage(context.Background(), "ride-1", "7", "", picture.Bytes()); !errors.Is(err, domain.ErrRoomLocked) || !pictures.deleted {
		t.Fatalf("concurrently-locked picture upload: %v, cleanup %v", err, pictures.deleted)
	}
}

type atomicChatHistory struct {
	chatHistory
	appendWithParticipantsCalls int
	isLockedCalls               int
	isMemberCalls               int
	roomParticipantsCalls       int
	appendCalls                 int
	onAppend                    func()
}

func (history *atomicChatHistory) Append(ctx context.Context, message domain.Message) error {
	history.appendCalls++
	return history.chatHistory.Append(ctx, message)
}

func (history *atomicChatHistory) IsLocked(ctx context.Context, roomID string) (bool, error) {
	history.isLockedCalls++
	return history.chatHistory.IsLocked(ctx, roomID)
}

func (history *atomicChatHistory) IsMember(ctx context.Context, roomID, userID string) (bool, error) {
	history.isMemberCalls++
	return history.chatHistory.IsMember(ctx, roomID, userID)
}

func (history *atomicChatHistory) RoomParticipants(ctx context.Context, roomID string) (string, string, error) {
	history.roomParticipantsCalls++
	return history.chatHistory.RoomParticipants(ctx, roomID)
}

func (history *atomicChatHistory) AppendWithParticipants(_ context.Context, message domain.Message) (string, string, error) {
	history.appendWithParticipantsCalls++
	if history.locked {
		return "", "", domain.ErrRoomLocked
	}
	history.messages = append(history.messages, message)
	if history.onAppend != nil {
		history.onAppend()
	}
	return history.passengerID, history.driverID, nil
}

type contextCheckingEventPublisher struct {
	events       []event.Envelope
	ctxErr       error
	hasDeadline  bool
	publishCalls int
}

func (publisher *contextCheckingEventPublisher) Publish(ctx context.Context, envelope event.Envelope) error {
	publisher.publishCalls++
	publisher.ctxErr = ctx.Err()
	_, publisher.hasDeadline = ctx.Deadline()
	publisher.events = append(publisher.events, envelope)
	return nil
}

func TestChatRelayUsesAtomicAppenderFastPathAndDetachesPublishContext(t *testing.T) {
	ctx, cancel := context.WithCancel(context.Background())
	defer cancel()

	history := &atomicChatHistory{
		passengerID: "7", driverID: "8",
		onAppend: cancel,
	}
	publisher := &contextCheckingEventPublisher{}
	service := newChatService(history).WithEventPublisher(publisher)

	if err := service.Relay(ctx, domain.Message{
		RoomID:   "ride-1",
		SenderID: "7",
		Body:     "atomic relay",
	}); err != nil {
		t.Fatalf("Relay() error = %v", err)
	}
	if history.appendWithParticipantsCalls != 1 {
		t.Fatalf("AppendWithParticipants calls = %d, want 1", history.appendWithParticipantsCalls)
	}
	if history.isLockedCalls != 0 || history.isMemberCalls != 0 || history.appendCalls != 0 || history.roomParticipantsCalls != 0 {
		t.Fatalf("unexpected fallback calls: isLocked=%d isMember=%d append=%d participants=%d",
			history.isLockedCalls, history.isMemberCalls, history.appendCalls, history.roomParticipantsCalls)
	}
	if publisher.publishCalls != 1 {
		t.Fatalf("publishCalls = %d, want 1", publisher.publishCalls)
	}
	if publisher.ctxErr != nil || !publisher.hasDeadline {
		t.Fatalf("publish context should be detached with deadline: err=%v hasDeadline=%v", publisher.ctxErr, publisher.hasDeadline)
	}
	if publisher.events[0].Scope.PassengerID != "7" || publisher.events[0].Scope.DriverID != "8" {
		t.Fatalf("event scope = %#v, want passenger 7 / driver 8", publisher.events[0].Scope)
	}
}

func TestChatCannotBeClosedWhileTheRideIsInProgress(t *testing.T) {
	for _, status := range []string{"assigned", "accepted", "arrived", "in_transit"} {
		t.Run(status, func(t *testing.T) {
			history := &chatHistory{passengerID: "7", driverID: "8"}
			service := application.NewService(application.Dependencies{History: history}).
				WithRideAssignmentLookup(chatAssignmentLookup{
					assignment: application.RideAssignment{RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: status},
					found:      true,
				})

			err := service.ResolveForUser(context.Background(), "ride-1", "7")

			if !errors.Is(err, domain.ErrRideInProgress) {
				t.Fatalf("ResolveForUser() error = %v, want ErrRideInProgress", err)
			}
			if history.locked {
				t.Fatal("chat was closed during the ride")
			}
		})
	}
}

func TestChatCanBeClosedAfterTheRideEnds(t *testing.T) {
	completedAt := time.Now().Add(-time.Minute)
	history := &chatHistory{passengerID: "7", driverID: "8"}
	service := application.NewService(application.Dependencies{History: history}).
		WithRideAssignmentLookup(chatAssignmentLookup{
			assignment: application.RideAssignment{
				RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: "completed", CompletedAt: &completedAt,
			},
			found: true,
		})

	if err := service.ResolveForUser(context.Background(), "ride-1", "8"); err != nil {
		t.Fatalf("ResolveForUser() error = %v", err)
	}
	if !history.locked {
		t.Fatal("chat was not closed")
	}
}

func TestChatRelayStoresAResentClientMessageOnce(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	publisher := &chatEventPublisher{}
	service := newChatService(history).WithEventPublisher(publisher)
	send := func(createdAt string) {
		t.Helper()
		if err := service.Relay(context.Background(), domain.Message{
			ClientMessageID: "c-1",
			RoomID:          "ride-1",
			SenderID:        "7",
			Body:            "Ok",
			CreatedAt:       createdAt,
		}); err != nil {
			t.Fatalf("relay: %v", err)
		}
	}

	send("2026-12-07T01:00:00Z")
	send("2026-12-07T01:00:09Z")

	if len(history.messages) != 1 {
		t.Fatalf("stored %d messages, want 1", len(history.messages))
	}
	if len(publisher.events) != 2 || publisher.events[0].ID != publisher.events[1].ID {
		t.Fatalf("resend should echo the stored message again, got %d events", len(publisher.events))
	}
	var payload struct {
		ClientMessageID string `json:"client_message_id"`
		CreatedAt       string `json:"created_at"`
	}
	if err := json.Unmarshal(publisher.events[1].Payload, &payload); err != nil {
		t.Fatal(err)
	}
	if payload.ClientMessageID != "c-1" || payload.CreatedAt != "2026-12-07T01:00:00Z" {
		t.Fatalf("resend echo = %+v, want the first copy", payload)
	}
}

func TestChatRelayKeepsClientMessageIDsPerSender(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	service := newChatService(history)
	for _, sender := range []string{"7", "8"} {
		if err := service.Relay(context.Background(), domain.Message{
			ClientMessageID: "same", RoomID: "ride-1", SenderID: sender, Body: "Here",
		}); err != nil {
			t.Fatalf("relay from %s: %v", sender, err)
		}
	}
	if len(history.messages) != 2 || history.messages[0].ID == history.messages[1].ID {
		t.Fatalf("senders sharing a client ID collided: %#v", history.messages)
	}
}

func TestChatRelayRejectsMalformedClientMessageIDs(t *testing.T) {
	service := newChatService(&chatHistory{passengerID: "7", driverID: "8"})
	for _, clientMessageID := range []string{"has space", "line\nbreak", string(bytes.Repeat([]byte("a"), 65))} {
		err := service.Relay(context.Background(), domain.Message{
			ClientMessageID: clientMessageID, RoomID: "ride-1", SenderID: "7", Body: "Hi",
		})
		if !errors.Is(err, domain.ErrInvalidMessage) {
			t.Fatalf("client ID %q: error = %v, want %v", clientMessageID, err, domain.ErrInvalidMessage)
		}
	}
}

func TestResentPictureReturnsTheFirstUploadWithoutStoringAgain(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	pictures := &pictureStore{}
	service := application.NewService(application.Dependencies{History: history, Images: pictures}).WithRideAssignmentLookup(chatAssignmentLookup{assignment: application.RideAssignment{RideID: "ride-1", PassengerID: "7", DriverID: "8", Status: "assigned"}, found: true})
	var picture bytes.Buffer
	if err := png.Encode(&picture, image.NewRGBA(image.Rect(0, 0, 2, 2))); err != nil {
		t.Fatal(err)
	}

	first, err := service.SendImage(context.Background(), "ride-1", "7", "img-1", picture.Bytes())
	if err != nil {
		t.Fatalf("first upload: %v", err)
	}
	again, err := service.SendImage(context.Background(), "ride-1", "7", "img-1", picture.Bytes())
	if err != nil {
		t.Fatalf("resent upload: %v", err)
	}

	if again.ID != first.ID || again.ClientMessageID != "img-1" {
		t.Fatalf("resent upload = %#v, want %#v", again, first)
	}
	if pictures.storeCalls != 1 || pictures.deleted || len(history.messages) != 1 {
		t.Fatalf("resent upload stored again: storeCalls=%d deleted=%v messages=%d", pictures.storeCalls, pictures.deleted, len(history.messages))
	}
}

func TestChatMessagePagesWalkHistoryWithoutGapsOrRepeats(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	for index := range 250 {
		history.messages = append(history.messages, domain.Message{
			ID: fmt.Sprintf("m%03d", index), RoomID: "ride-1", SenderID: "8", Body: "hi",
		})
	}
	service := newChatService(history)

	var seen []string
	before := ""
	for pages := 1; ; pages++ {
		page, err := service.MessagePageForUser(context.Background(), "ride-1", "7", before, 50)
		if err != nil {
			t.Fatalf("page %d: %v", pages, err)
		}
		if len(page.Messages) != 50 {
			t.Fatalf("page %d has %d messages, want 50", pages, len(page.Messages))
		}
		ids := make([]string, 0, len(page.Messages))
		for _, message := range page.Messages {
			ids = append(ids, message.ID)
		}
		seen = append(ids, seen...)
		if !page.HasMore {
			if pages != 5 {
				t.Fatalf("history ended after %d pages, want 5", pages)
			}
			break
		}
		before = page.Messages[0].ID
	}
	if len(seen) != 250 || seen[0] != "m000" || seen[249] != "m249" {
		t.Fatalf("walked %d messages from %s to %s", len(seen), seen[0], seen[len(seen)-1])
	}
	for index := 1; index < len(seen); index++ {
		if seen[index-1] >= seen[index] {
			t.Fatalf("history out of order or repeated at %d: %s then %s", index, seen[index-1], seen[index])
		}
	}
}

func TestChatMessagePageRejectsBadRequestsAndOutsiders(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8", messages: []domain.Message{{ID: "m1", RoomID: "ride-1", SenderID: "8", Body: "hi"}}}
	service := newChatService(history)
	for _, limit := range []int{0, application.MaxMessagePageSize + 1} {
		if _, err := service.MessagePageForUser(context.Background(), "ride-1", "7", "", limit); !errors.Is(err, domain.ErrInvalidMessage) {
			t.Fatalf("limit %d error = %v, want %v", limit, err, domain.ErrInvalidMessage)
		}
	}
	if _, err := service.MessagePageForUser(context.Background(), "ride-1", "outsider", "", 10); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider error = %v, want %v", err, domain.ErrForbidden)
	}
	page, err := service.MessagePageForUser(context.Background(), "ride-1", "7", "unknown", 10)
	if err != nil || len(page.Messages) != 0 || page.HasMore {
		t.Fatalf("unknown cursor = %#v, %v", page, err)
	}
}

func TestChatUnreadSummaryCountsOnlyTheOtherSidesUnreadMessages(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8", messages: []domain.Message{
		{ID: "m1", RoomID: "ride-1", SenderID: "8", Body: "read", Seen: true, CreatedAt: "2026-12-07T01:00:00Z"},
		{ID: "m2", RoomID: "ride-1", SenderID: "8", Body: "early", CreatedAt: "2026-12-07T01:01:00Z"},
		{ID: "m3", RoomID: "ride-1", SenderID: "7", Body: "mine", CreatedAt: "2026-12-07T01:02:00Z"},
		{ID: "m4", RoomID: "ride-1", SenderID: "8", Body: "late", CreatedAt: "2026-12-07T01:03:00Z"},
	}}
	service := newChatService(history)

	summary, err := service.UnreadSummaryForUser(context.Background(), "ride-1", "7", time.Time{})
	if err != nil || summary.Count != 2 || summary.LatestPeerMessageAt != "2026-12-07T01:03:00Z" {
		t.Fatalf("summary = %#v, %v", summary, err)
	}
	after := time.Date(2026, 12, 7, 1, 2, 0, 0, time.UTC)
	summary, err = service.UnreadSummaryForUser(context.Background(), "ride-1", "7", after)
	if err != nil || summary.Count != 1 {
		t.Fatalf("summary after %s = %#v, %v", after, summary, err)
	}
	if _, err := service.UnreadSummaryForUser(context.Background(), "ride-1", "outsider", time.Time{}); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider error = %v, want %v", err, domain.ErrForbidden)
	}
}

func TestChatSendTextOverHTTPStoresOnceAndHonoursRoomState(t *testing.T) {
	history := &chatHistory{passengerID: "7", driverID: "8"}
	service := newChatService(history)

	first, err := service.SendText(context.Background(), "ride-1", "7", "c-1", "  Near the gate  ")
	if err != nil || first.Body != "Near the gate" || first.ClientMessageID != "c-1" {
		t.Fatalf("first send = %#v, %v", first, err)
	}
	again, err := service.SendText(context.Background(), "ride-1", "7", "c-1", "Near the gate")
	if err != nil || again.ID != first.ID || len(history.messages) != 1 {
		t.Fatalf("resend = %#v, %v, stored %d", again, err, len(history.messages))
	}
	if _, err := service.SendText(context.Background(), "ride-1", "7", "c-2", "   "); !errors.Is(err, domain.ErrInvalidMessage) {
		t.Fatalf("blank text error = %v, want %v", err, domain.ErrInvalidMessage)
	}
	if _, err := service.SendText(context.Background(), "ride-1", "outsider", "c-3", "Hi"); !errors.Is(err, domain.ErrForbidden) {
		t.Fatalf("outsider error = %v, want %v", err, domain.ErrForbidden)
	}
	history.locked = true
	if _, err := service.SendText(context.Background(), "ride-1", "7", "c-4", "Hi"); !errors.Is(err, domain.ErrRoomLocked) {
		t.Fatalf("closed room error = %v, want %v", err, domain.ErrRoomLocked)
	}
}
