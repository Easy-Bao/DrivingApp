package app

import (
	"bytes"
	"context"
	"crypto/sha256"
	"encoding/hex"
	"errors"
	"fmt"
	"image"
	_ "image/jpeg"
	_ "image/png"
	"log/slog"
	"net/http"
	"slices"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/chat/domain"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
)

const (
	_maxRoomIDBytes          = 128
	_maxParticipantBytes     = 128
	_maxMessageBytes         = 4096
	_maxClientMessageIDBytes = 64
	_chatEventPublishTimeout = 2 * time.Second
)

type Service struct {
	images      ImageStore
	history     RoomStore
	events      EventPublisher
	assignments RideAssignmentLookup
	logger      *slog.Logger
}

type Dependencies struct {
	History RoomStore
	Images  ImageStore
}

func NewService(dependencies Dependencies) *Service {
	return &Service{history: dependencies.History, images: dependencies.Images, logger: slog.Default()}
}

func (service *Service) WithEventPublisher(publisher EventPublisher) *Service {
	if service != nil {
		service.events = publisher
	}
	return service
}

func (service *Service) WithRideAssignmentLookup(
	lookup RideAssignmentLookup,
) *Service {
	if service != nil {
		service.assignments = lookup
	}
	return service
}

func (service *Service) WithLogger(logger *slog.Logger) *Service {
	if service != nil && logger != nil {
		service.logger = logger
	}
	return service
}

func (service *Service) log() *slog.Logger {
	if service != nil && service.logger != nil {
		return service.logger
	}
	return slog.Default()
}

func (service *Service) Relay(ctx context.Context, message domain.Message) error {
	_, err := service.relay(ctx, message)
	return err
}

// SendText stores a text message sent over HTTP, for networks that block the
// websocket upgrade. A repeated client message ID returns the first copy.
func (service *Service) SendText(ctx context.Context, roomID, userID, clientMessageID, text string) (domain.Message, error) {
	allowed, err := service.CanAccessRoom(ctx, roomID, userID)
	if err != nil {
		return domain.Message{}, err
	}
	if !allowed {
		locked, lockErr := service.roomLocked(ctx, roomID)
		if lockErr == nil && locked {
			return domain.Message{}, domain.ErrRoomLocked
		}
		return domain.Message{}, domain.ErrForbidden
	}
	return service.relay(ctx, domain.Message{
		ClientMessageID: clientMessageID,
		RoomID:          roomID,
		SenderID:        userID,
		Body:            strings.TrimSpace(text),
		CreatedAt:       time.Now().UTC().Format(time.RFC3339Nano),
	})
}

func (service *Service) roomLocked(ctx context.Context, roomID string) (bool, error) {
	if !validRoomID(roomID) || service == nil || service.history == nil {
		return false, domain.ErrRoomUnavailable
	}
	return service.history.IsLocked(ctx, roomID)
}

// relay returns the stored message, which is the earlier copy when the sender
// repeats a client message ID.
func (service *Service) relay(ctx context.Context, message domain.Message) (domain.Message, error) {
	invalidRoomID := !validRoomID(message.RoomID)
	invalidSenderID := !validParticipantID(message.SenderID)
	invalidMessageLength := (strings.TrimSpace(message.Body) == "" && message.ImageKey == "") || len(message.Body) > _maxMessageBytes
	if invalidRoomID || invalidSenderID || invalidMessageLength || !validClientMessageID(message.ClientMessageID) {
		return domain.Message{}, domain.ErrInvalidMessage
	}
	if service == nil || service.history == nil {
		return domain.Message{}, domain.ErrRoomUnavailable
	}
	assignment, err := service.communicationAssignment(ctx, message.RoomID, message.SenderID)
	if err != nil {
		return domain.Message{}, err
	}
	if message.ClientMessageID != "" {
		message.ID = clientScopedMessageID(message.RoomID, message.SenderID, message.ClientMessageID)
		existing, found, err := service.history.FindMessage(ctx, message.RoomID, message.ID)
		if err != nil {
			return domain.Message{}, fmt.Errorf("find resent chat message: %w", err)
		}
		if found {
			// The sender missed the first echo, so it hears it again.
			service.publishRealtimeMessageWithParticipants(ctx, existing, assignment.PassengerID, assignment.DriverID)
			return existing, nil
		}
	}
	if message.ID == "" {
		message.ID = event.NewID()
	}
	createdAt, err := time.Parse(time.RFC3339Nano, message.CreatedAt)
	if message.CreatedAt == "" || err != nil {
		createdAt = time.Now()
	}
	// The database keeps microseconds; cached copies and read receipts must
	// carry the same instant or the newest message never reads as seen.
	message.CreatedAt = createdAt.UTC().Truncate(time.Microsecond).Format(time.RFC3339Nano)
	passengerID, driverID, err := service.history.AppendWithParticipants(ctx, message)
	if err != nil {
		return domain.Message{}, fmt.Errorf("append chat message: %w", err)
	}
	service.publishRealtimeMessageWithParticipants(ctx, message, passengerID, driverID)
	return message, nil
}

// clientScopedMessageID derives the stored ID from the sender's label, so a
// resend lands on the same row and one sender cannot claim another's ID.
func clientScopedMessageID(roomID, senderID, clientMessageID string) string {
	sum := sha256.Sum256([]byte("chat-message\x00" + roomID + "\x00" + senderID + "\x00" + clientMessageID))
	return hex.EncodeToString(sum[:16])
}

func validClientMessageID(value string) bool {
	if len(value) > _maxClientMessageIDBytes {
		return false
	}
	for _, character := range value {
		isLetter := (character >= 'a' && character <= 'z') || (character >= 'A' && character <= 'Z')
		isDigit := character >= '0' && character <= '9'
		if !isLetter && !isDigit && character != '-' && character != '_' {
			return false
		}
	}
	return true
}

func (service *Service) PublishTyping(ctx context.Context, roomID, senderID string, isTyping bool) error {
	if !validRoomID(roomID) || !validParticipantID(senderID) {
		return domain.ErrInvalidMessage
	}
	allowed, err := service.CanAccessRoom(ctx, roomID, senderID)
	if err != nil {
		return fmt.Errorf("authorize chat typing event: %w", err)
	}
	if !allowed {
		return domain.ErrForbidden
	}
	if service.events == nil {
		return nil
	}

	envelope, err := event.New(
		event.NewID(),
		event.ChatTypingChanged,
		time.Now().UTC(),
		event.Scope{RoomID: roomID},
		map[string]any{"sender_id": senderID, "is_typing": isTyping},
	)
	if err != nil {
		return fmt.Errorf("construct chat typing event: %w", err)
	}
	if err := service.events.Publish(ctx, envelope); err != nil {
		service.log().WarnContext(ctx, "publish chat typing event failed", "error", err)
	}
	return nil
}

func (service *Service) publishRealtimeMessageWithParticipants(
	ctx context.Context,
	message domain.Message,
	passengerID string,
	driverID string,
) {
	if service.events == nil || passengerID == "" || driverID == "" {
		return
	}
	occurredAt, err := time.Parse(time.RFC3339Nano, message.CreatedAt)
	if err != nil {
		occurredAt = time.Now().UTC()
	}
	envelope, err := event.New(
		message.ID,
		event.ChatMessageCreated,
		occurredAt,
		event.Scope{RoomID: message.RoomID, PassengerID: passengerID, DriverID: driverID},
		map[string]any{
			"id":                message.ID,
			"client_message_id": message.ClientMessageID,
			"has_image":         message.ImageKey != "",
			"room_id":           message.RoomID,
			"sender_id":         message.SenderID,
			"text":              message.Body,
			"created_at":        occurredAt.UTC().Format(time.RFC3339Nano),
		},
	)
	if err != nil {
		service.log().ErrorContext(ctx, "construct chat notification event failed", "error", err)
		return
	}
	publishCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), _chatEventPublishTimeout)
	defer cancel()
	if err := service.events.Publish(publishCtx, envelope); err != nil {
		service.log().WarnContext(ctx, "publish chat notification event failed", "error", err)
	}
}

func (service *Service) OpenRideRoom(ctx context.Context, rideID, actorID string) error {
	if !validRoomID(rideID) || !validParticipantID(actorID) {
		return domain.ErrInvalidRoom
	}
	if service == nil || service.history == nil {
		return domain.ErrRoomUnavailable
	}
	rideAssignment, err := service.communicationAssignment(ctx, rideID, actorID)
	if err != nil {
		return err
	}
	existingPassengerID, existingDriverID, err := service.history.RoomParticipants(ctx, rideID)
	if err != nil {
		return fmt.Errorf("load chat room participants: %w", err)
	}
	if existingPassengerID != "" || existingDriverID != "" {
		if existingPassengerID != rideAssignment.PassengerID || existingDriverID != rideAssignment.DriverID {
			return domain.ErrRoomConflict
		}
		locked, err := service.history.IsLocked(ctx, rideID)
		if err != nil {
			return fmt.Errorf("check chat room lock: %w", err)
		}
		if locked {
			return domain.ErrRoomLocked
		}
		return nil
	}
	if err := service.history.CreateRoom(
		ctx,
		rideID,
		rideAssignment.PassengerID,
		rideAssignment.DriverID,
	); err != nil {
		return fmt.Errorf("create chat room: %w", err)
	}
	return nil
}

func (service *Service) participantAssignment(
	ctx context.Context,
	rideID string,
	actorID string,
) (RideAssignment, error) {
	if service == nil || service.assignments == nil {
		return RideAssignment{}, domain.ErrRoomUnavailable
	}
	rideAssignment, found, err := service.assignments.ForRide(ctx, rideID)
	if err != nil {
		service.log().WarnContext(ctx, "load ride assignment for chat authorization failed", "error", err)
		return RideAssignment{}, domain.ErrRoomUnavailable
	}
	if !found {
		return RideAssignment{}, domain.ErrForbidden
	}
	actorIsNotParticipant := actorID != rideAssignment.PassengerID && actorID != rideAssignment.DriverID
	if actorIsNotParticipant {
		return RideAssignment{}, domain.ErrForbidden
	}
	return rideAssignment, nil
}

func (service *Service) communicationAssignment(ctx context.Context, roomID, userID string) (RideAssignment, error) {
	value, err := service.participantAssignment(ctx, roomID, userID)
	if err != nil {
		return value, err
	}
	if !value.AllowsCommunication() {
		return value, domain.ErrRoomLocked
	}
	return value, nil
}

func (service *Service) CanReadRoom(ctx context.Context, roomID, userID string) (bool, error) {
	_, err := service.readableRoomScope(ctx, roomID, userID)
	if errors.Is(err, domain.ErrForbidden) {
		return false, nil
	}
	return err == nil, err
}

func (service *Service) readableRoomScope(ctx context.Context, roomID, userID string) (event.Scope, error) {
	if !validRoomID(roomID) || !validParticipantID(userID) {
		return event.Scope{}, domain.ErrForbidden
	}
	if service == nil || service.history == nil {
		return event.Scope{}, domain.ErrRoomUnavailable
	}
	assignment, err := service.participantAssignment(ctx, roomID, userID)
	if err != nil {
		return event.Scope{}, err
	}
	passengerID, driverID, err := service.history.RoomParticipants(ctx, roomID)
	if err != nil {
		return event.Scope{}, fmt.Errorf("load chat participants: %w", err)
	}
	if (passengerID != "" || driverID != "") && userID != passengerID && userID != driverID {
		return event.Scope{}, domain.ErrForbidden
	}
	scope := event.Scope{RoomID: roomID}
	if passengerID == assignment.PassengerID {
		scope.PassengerID = passengerID
	}
	if driverID == assignment.DriverID {
		scope.DriverID = driverID
	}
	return scope, nil
}

func (service *Service) Messages(ctx context.Context, roomID string) ([]domain.Message, error) {
	if !validRoomID(roomID) {
		return nil, domain.ErrInvalidRoom
	}
	if service == nil || service.history == nil {
		return nil, domain.ErrRoomUnavailable
	}
	messages, err := service.history.Messages(ctx, roomID)
	if err != nil {
		return nil, fmt.Errorf("load chat messages: %w", err)
	}
	return slices.Clone(messages), nil
}

const MaxMessagePageSize = 100

type MessagePage struct {
	Messages []domain.Message
	HasMore  bool
}

// MessagePageForUser returns up to limit messages older than beforeID, or the
// newest ones when beforeID is empty, oldest first.
func (service *Service) MessagePageForUser(ctx context.Context, roomID, userID, beforeID string, limit int) (MessagePage, error) {
	invalidCursor := beforeID != "" && !validChatIdentifier(beforeID, _maxRoomIDBytes)
	if limit <= 0 || limit > MaxMessagePageSize || invalidCursor {
		return MessagePage{}, domain.ErrInvalidMessage
	}
	allowed, err := service.CanReadRoom(ctx, roomID, userID)
	if err != nil {
		return MessagePage{}, err
	}
	if !allowed {
		return MessagePage{}, domain.ErrForbidden
	}
	// One extra message tells whether an older page exists.
	messages, err := service.messagesBefore(ctx, roomID, beforeID, limit+1)
	if err != nil {
		return MessagePage{}, fmt.Errorf("load chat message page: %w", err)
	}
	hasMore := len(messages) > limit
	if hasMore {
		messages = messages[len(messages)-limit:]
	}
	return MessagePage{Messages: slices.Clone(messages), HasMore: hasMore}, nil
}

// UnreadSummaryForUser counts the other participant's messages the user has
// not read; after, when set, also hides messages up to that time.
func (service *Service) UnreadSummaryForUser(ctx context.Context, roomID, userID string, after time.Time) (domain.UnreadSummary, error) {
	allowed, err := service.CanReadRoom(ctx, roomID, userID)
	if err != nil {
		return domain.UnreadSummary{}, err
	}
	if !allowed {
		return domain.UnreadSummary{}, domain.ErrForbidden
	}
	if counter, ok := service.history.(UnreadCounter); ok {
		summary, err := counter.UnreadSummary(ctx, roomID, userID, after)
		if err != nil {
			return domain.UnreadSummary{}, fmt.Errorf("count unread chat messages: %w", err)
		}
		return summary, nil
	}
	messages, err := service.history.Messages(ctx, roomID)
	if err != nil {
		return domain.UnreadSummary{}, fmt.Errorf("load chat messages: %w", err)
	}
	var summary domain.UnreadSummary
	var latest time.Time
	for _, message := range messages {
		if message.SenderID == userID {
			continue
		}
		createdAt, err := time.Parse(time.RFC3339Nano, message.CreatedAt)
		if err != nil {
			continue
		}
		if createdAt.After(latest) {
			latest = createdAt
			summary.LatestPeerMessageAt = createdAt.UTC().Format(time.RFC3339Nano)
		}
		if !message.Seen && createdAt.After(after) {
			summary.Count++
		}
	}
	return summary, nil
}

func (service *Service) messagesBefore(ctx context.Context, roomID, beforeID string, limit int) ([]domain.Message, error) {
	if pager, ok := service.history.(MessagePager); ok {
		return pager.MessagesBefore(ctx, roomID, beforeID, limit)
	}
	messages, err := service.history.Messages(ctx, roomID)
	if err != nil {
		return nil, err
	}
	end := len(messages)
	if beforeID != "" {
		end = slices.IndexFunc(messages, func(message domain.Message) bool { return message.ID == beforeID })
		if end < 0 {
			return []domain.Message{}, nil
		}
	}
	return messages[max(0, end-limit):end], nil
}

func (service *Service) Resolve(ctx context.Context, roomID string) error {
	if !validRoomID(roomID) {
		return domain.ErrInvalidRoom
	}
	if service == nil || service.history == nil {
		return domain.ErrRoomUnavailable
	}
	if err := service.history.Resolve(ctx, roomID); err != nil {
		return fmt.Errorf("resolve chat room: %w", err)
	}
	return nil
}

func (service *Service) CanAccessRoom(ctx context.Context, roomID, userID string) (bool, error) {
	invalidRoomID := !validRoomID(roomID)
	invalidUserID := !validParticipantID(userID)
	if invalidRoomID || invalidUserID {
		return false, nil
	}
	if service == nil || service.history == nil {
		return false, domain.ErrRoomUnavailable
	}
	if _, err := service.communicationAssignment(ctx, roomID, userID); err != nil {
		if errors.Is(err, domain.ErrForbidden) || errors.Is(err, domain.ErrRoomLocked) {
			return false, nil
		}
		return false, err
	}
	member, err := service.history.IsMember(ctx, roomID, userID)
	if err != nil {
		return false, fmt.Errorf("check chat room membership: %w", err)
	}
	if !member {
		return false, nil
	}
	locked, err := service.history.IsLocked(ctx, roomID)
	if err != nil {
		return false, fmt.Errorf("check chat room lock: %w", err)
	}
	if locked {
		return false, nil
	}
	return true, nil
}

func (service *Service) MessagesForUser(ctx context.Context, roomID, userID string) ([]domain.Message, error) {
	allowed, err := service.CanReadRoom(ctx, roomID, userID)
	if err != nil {
		return nil, err
	}
	if !allowed {
		return nil, domain.ErrForbidden
	}
	return service.Messages(ctx, roomID)
}

func (service *Service) ResolveForUser(ctx context.Context, roomID, userID string) error {
	allowed, err := service.CanAccessRoom(ctx, roomID, userID)
	if err != nil {
		return err
	}
	if !allowed {
		return domain.ErrForbidden
	}
	assignment, err := service.participantAssignment(ctx, roomID, userID)
	if err != nil {
		return err
	}
	if assignment.InProgress() {
		return domain.ErrRideInProgress
	}
	return service.Resolve(ctx, roomID)
}

func validRoomID(value string) bool {
	return validChatIdentifier(value, _maxRoomIDBytes)
}

func validParticipantID(value string) bool {
	return validChatIdentifier(value, _maxParticipantBytes)
}

func validChatIdentifier(value string, maxBytes int) bool {
	return value != "" && len(value) <= maxBytes && !strings.ContainsAny(value, "\r\n")
}

const MaxImageBytes = 5 << 20

func (service *Service) SendImage(ctx context.Context, roomID, userID, clientMessageID string, content []byte) (domain.Message, error) {
	if !validRoomID(roomID) || !validParticipantID(userID) || !validClientMessageID(clientMessageID) {
		return domain.Message{}, domain.ErrInvalidMessage
	}
	if service == nil || service.history == nil || service.images == nil {
		return domain.Message{}, domain.ErrRoomUnavailable
	}
	if _, err := service.communicationAssignment(ctx, roomID, userID); err != nil {
		return domain.Message{}, err
	}
	if len(content) == 0 || len(content) > MaxImageBytes {
		return domain.Message{}, domain.ErrInvalidMessage
	}
	config, format, err := image.DecodeConfig(bytes.NewReader(content))
	if err != nil || (format != "jpeg" && format != "png") || config.Width <= 0 || config.Height <= 0 || int64(config.Width)*int64(config.Height) > 24000000 {
		return domain.Message{}, domain.ErrInvalidMessage
	}
	locked, err := service.history.IsLocked(ctx, roomID)
	if err != nil {
		return domain.Message{}, fmt.Errorf("check chat room lock: %w", err)
	}
	if locked {
		return domain.Message{}, domain.ErrRoomLocked
	}
	member, err := service.history.IsMember(ctx, roomID, userID)
	if err != nil {
		return domain.Message{}, fmt.Errorf("check chat room membership: %w", err)
	}
	if !member {
		return domain.Message{}, domain.ErrForbidden
	}
	if clientMessageID != "" {
		existing, found, err := service.history.FindMessage(ctx, roomID, clientScopedMessageID(roomID, userID, clientMessageID))
		if err != nil {
			return domain.Message{}, fmt.Errorf("find resent chat picture: %w", err)
		}
		if found {
			return existing, nil
		}
	}
	key, err := service.images.Store(ctx, content)
	if err != nil {
		return domain.Message{}, fmt.Errorf("store chat picture: %w", err)
	}
	stored, err := service.relay(ctx, domain.Message{
		ClientMessageID: clientMessageID,
		RoomID:          roomID,
		SenderID:        userID,
		ImageKey:        key,
		CreatedAt:       time.Now().UTC().Format(time.RFC3339Nano),
	})
	if err != nil || stored.ImageKey != key {
		service.deletePictureBestEffort(ctx, key)
	}
	if err != nil {
		return domain.Message{}, err
	}
	return stored, nil
}

func (service *Service) deletePictureBestEffort(ctx context.Context, key string) {
	cleanupContext, cancel := context.WithTimeout(context.WithoutCancel(ctx), 5*time.Second)
	defer cancel()
	if err := service.images.Delete(cleanupContext, key); err != nil {
		service.log().WarnContext(ctx, "remove unused chat picture failed", "error", err)
	}
}

func (service *Service) Image(ctx context.Context, roomID, userID, messageID string) ([]byte, string, error) {
	messageID = strings.TrimSpace(messageID)
	if messageID == "" {
		return nil, "", domain.ErrForbidden
	}
	allowed, err := service.CanReadRoom(ctx, roomID, userID)
	if err != nil {
		return nil, "", err
	}
	if !allowed {
		return nil, "", domain.ErrForbidden
	}
	message, found, err := service.history.FindMessage(ctx, roomID, messageID)
	if err != nil {
		return nil, "", fmt.Errorf("load chat message: %w", err)
	}
	if !found || message.ImageKey == "" {
		return nil, "", domain.ErrForbidden
	}
	if service.images == nil {
		return nil, "", domain.ErrRoomUnavailable
	}
	content, err := service.images.Read(ctx, message.ImageKey, MaxImageBytes)
	if err != nil {
		return nil, "", err
	}
	return content, http.DetectContentType(content), nil
}

func (service *Service) MarkRead(ctx context.Context, roomID, userID, messageID string) error {
	messageID = strings.TrimSpace(messageID)
	if messageID == "" {
		return domain.ErrInvalidMessage
	}
	scope, err := service.readableRoomScope(ctx, roomID, userID)
	if err != nil {
		return err
	}
	message, found, err := service.history.FindMessage(ctx, roomID, messageID)
	if err != nil {
		return fmt.Errorf("load chat message: %w", err)
	}
	if !found || message.SenderID == userID {
		return domain.ErrInvalidMessage
	}
	created, err := time.Parse(time.RFC3339Nano, message.CreatedAt)
	if err != nil {
		return domain.ErrInvalidMessage
	}
	through := created.UTC().Format("2006-01-02T15:04:05.000000000Z")
	if err := service.history.MarkRead(ctx, roomID, userID, through); err != nil {
		return fmt.Errorf("save chat receipt: %w", err)
	}
	if service.events != nil {
		envelope, err := event.New(
			event.NewID(),
			event.ChatMessagesRead,
			time.Now().UTC(),
			scope,
			map[string]any{"sender_id": userID, "read_through": through},
		)
		if err != nil {
			return err
		}
		publishCtx, cancel := context.WithTimeout(context.WithoutCancel(ctx), _chatEventPublishTimeout)
		err = service.events.Publish(publishCtx, envelope)
		cancel()
		if err != nil {
			service.log().WarnContext(ctx, "publish chat receipt failed", "error", err)
		}
	}
	return nil
}
