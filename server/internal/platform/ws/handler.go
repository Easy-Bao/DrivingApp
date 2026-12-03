package ws

import (
	"context"
	"errors"
	"log/slog"
	"net/http"
	"strings"
	"sync"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/platform/events"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/middleware"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/httpx/response"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/security"
	"github.com/gorilla/websocket"
)

const (
	_maximumMessageSize = 16 << 10
	_pongWait           = 25 * time.Second
	_pingPeriod         = 20 * time.Second
	_writeWait          = 10 * time.Second
)

type IdentityAuthenticator interface {
	VerifyIdentity(token string) (security.Identity, error)
}

type ConnectionProtocol interface {
	ResolveTopics(ctx context.Context, request *http.Request, identity security.Identity) ([]string, error)
	HandleMessage(
		ctx context.Context,
		request *http.Request,
		identity security.Identity,
		isText bool,
		message []byte,
	) ([]byte, error)
	EncodeEnvelope(envelope event.Envelope) ([]byte, error)
}

// DriverAccess is the live-connection standing of a driver account. Allowed
// covers account status and verification; PoolEligible covers whether open
// ride requests broadcast to every driver should reach this connection.
type DriverAccess struct {
	Allowed      bool
	PoolEligible bool
}

type DriverAccessChecker interface {
	DriverAccess(ctx context.Context, driverID string) (DriverAccess, error)
}

type HandshakeError struct {
	StatusCode int
	Message    string
	Cause      error
}

func (handshakeError *HandshakeError) Error() string {
	if handshakeError == nil {
		return "websocket handshake rejected"
	}
	if handshakeError.Cause != nil {
		return handshakeError.Cause.Error()
	}
	return handshakeError.Message
}

func (handshakeError *HandshakeError) Unwrap() error {
	if handshakeError == nil {
		return nil
	}
	return handshakeError.Cause
}

type Handler struct {
	hub            *Hub
	authenticator  IdentityAuthenticator
	logger         *slog.Logger
	protocol       ConnectionProtocol
	driverAccess   DriverAccessChecker
	allowedOrigins map[string]struct{}
	upgrader       websocket.Upgrader
}

var _ http.Handler = (*Handler)(nil)

type HandlerOption func(*Handler)

type HandlerDependencies struct {
	Hub           *Hub
	Authenticator IdentityAuthenticator
	Protocol      ConnectionProtocol
	// DriverAccess gates driver connections on the server-push stream. When
	// set, suspended or unverified drivers are refused and shared ride
	// requests reach a driver only while that driver is online.
	DriverAccess DriverAccessChecker
}

func WithLogger(logger *slog.Logger) HandlerOption {
	return func(handler *Handler) {
		if logger != nil {
			handler.logger = logger
		}
	}
}

func WithAllowedOrigins(origins []string) HandlerOption {
	return func(handler *Handler) {
		for _, origin := range origins {
			if trimmed := strings.TrimSpace(origin); trimmed != "" {
				handler.allowedOrigins[trimmed] = struct{}{}
			}
		}
	}
}

func NewHandler(dependencies HandlerDependencies, options ...HandlerOption) *Handler {
	handler := &Handler{
		hub:            dependencies.Hub,
		authenticator:  dependencies.Authenticator,
		protocol:       dependencies.Protocol,
		driverAccess:   dependencies.DriverAccess,
		logger:         slog.Default(),
		allowedOrigins: make(map[string]struct{}),
	}
	for _, option := range options {
		if option != nil {
			option(handler)
		}
	}
	handler.upgrader = websocket.Upgrader{
		CheckOrigin: handler.originAllowed,
		// Idle sockets hand their write buffer back instead of holding one
		// for the life of the connection.
		WriteBufferPool: &sync.Pool{},
	}
	return handler
}

func (handler *Handler) ServeHTTP(writer http.ResponseWriter, request *http.Request) {
	missingHandler := handler == nil
	missingHub := handler != nil && handler.hub == nil
	missingAuthenticator := handler != nil && handler.authenticator == nil
	if missingHandler || missingHub || missingAuthenticator {
		response.Error(
			writer,
			http.StatusServiceUnavailable,
			"Live updates are temporarily unavailable. Please try again shortly.",
		)
		return
	}
	identity, ok := handler.identity(request)
	if !ok {
		response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return
	}
	// Connection ownership ends with the verified credential, even when pongs
	// keep the transport healthy. Protocol I/O inherits the same cancellation.
	connectionContext, cancelConnection := context.WithDeadline(request.Context(), identity.ExpiresAt)
	defer cancelConnection()
	request = request.WithContext(connectionContext)
	var topics []string
	var err error
	if handler.protocol == nil {
		topics, err = topicsForIdentity(identity)
	} else {
		topics, err = handler.protocol.ResolveTopics(request.Context(), request, identity)
	}
	if err != nil {
		if handshakeError, ok := errors.AsType[*HandshakeError](err); ok {
			response.Error(writer, handshakeError.StatusCode, handshakeError.Message)
			return
		}
		handler.logger.WarnContext(request.Context(), "resolve websocket subscription topics failed", "error", err)
		response.Error(writer, http.StatusForbidden, "You do not have permission to receive these live updates.")
		return
	}

	poolGate, err := handler.driverPoolGate(request.Context(), identity)
	if err != nil {
		if handshakeError, ok := errors.AsType[*HandshakeError](err); ok {
			response.Error(writer, handshakeError.StatusCode, handshakeError.Message)
			return
		}
		handler.logger.WarnContext(request.Context(), "check driver realtime access failed", "error", err)
		response.Error(
			writer,
			http.StatusServiceUnavailable,
			"Live updates are temporarily unavailable. Please try again shortly.",
		)
		return
	}

	if connectionContext.Err() != nil {
		response.Error(writer, http.StatusUnauthorized, "Your session has expired. Please sign in again to continue.")
		return
	}
	releaseConnection, acquired := handler.hub.AcquireConnection(identity.Subject)
	if !acquired {
		response.Error(
			writer,
			http.StatusTooManyRequests,
			"Too many active live connections. Please close an existing session and try again.",
		)
		return
	}
	defer releaseConnection()
	subscription := handler.hub.Subscribe(topics...)
	defer subscription.Close()
	connection, err := handler.upgrader.Upgrade(writer, request, nil)
	if err != nil {
		return
	}
	_ = connection.SetWriteDeadline(time.Time{})
	var closeOnce sync.Once
	debugMetricsEnabled := handler.logger.Enabled(request.Context(), slog.LevelDebug)
	var startedAt time.Time
	var stats *connectionWriteStats
	if debugMetricsEnabled {
		startedAt = time.Now()
		stats = &connectionWriteStats{}
	}
	closeConnection := func() {
		closeOnce.Do(func() {
			if err := connection.Close(); err != nil {
				handler.logger.DebugContext(request.Context(), "close realtime websocket failed", "error", err)
			}
		})
	}

	stopWriter := make(chan struct{})
	writerDone := make(chan struct{})
	serverMessages := make(chan []byte, 1)
	go handler.writePump(
		connectionContext,
		connection,
		subscription.Events(),
		serverMessages,
		stopWriter,
		writerDone,
		closeConnection,
		stats,
		poolGate,
	)
	readDone := make(chan struct{})
	go func() {
		handler.readPump(connection, request, identity, serverMessages, writerDone)
		close(readDone)
	}()
	select {
	case <-connectionContext.Done():
	case <-readDone:
	case <-writerDone:
		// A failed write is the first signal for a half-open socket. Stop
		// waiting on the reader so the subscription is scavenged immediately.
	}
	cancelConnection()
	close(stopWriter)
	closeConnection()
	<-readDone
	<-writerDone
	if debugMetricsEnabled {
		handler.logger.DebugContext(
			request.Context(),
			"realtime websocket closed",
			"request_id", middleware.RequestIDFromRequest(request),
			"role", identity.Role,
			"connection_duration_ms", time.Since(startedAt).Milliseconds(),
			"events_sent", stats.eventsSent,
			"pings_sent", stats.pingsSent,
		)
	}
}

func (handler *Handler) identity(request *http.Request) (security.Identity, bool) {
	token, ok := middleware.BearerToken(request.Header.Get("Authorization"))
	if !ok {
		return security.Identity{}, false
	}
	identity, err := handler.authenticator.VerifyIdentity(token)
	return identity, err == nil && identity.Subject != "" && identity.ExpiresAt.After(time.Now())
}

func (handler *Handler) originAllowed(request *http.Request) bool {
	origin := strings.TrimSpace(request.Header.Get("Origin"))
	if origin == "" {
		return true
	}
	_, allowed := handler.allowedOrigins[origin]
	return allowed
}

func (handler *Handler) readPump(
	connection *websocket.Conn,
	request *http.Request,
	identity security.Identity,
	serverMessages chan<- []byte,
	writerDone <-chan struct{},
) {
	connection.SetReadLimit(_maximumMessageSize)
	if err := connection.SetReadDeadline(connectionDeadline(request.Context(), _pongWait)); err != nil {
		return
	}
	connection.SetPongHandler(func(string) error {
		return connection.SetReadDeadline(connectionDeadline(request.Context(), _pongWait))
	})
	for {
		messageType, message, err := connection.ReadMessage()
		if err != nil || request.Context().Err() != nil {
			return
		}
		if handler.protocol == nil {
			// Server-push realtime sockets do not accept client data frames.
			return
		}
		responseMessage, protocolErr := handler.protocol.HandleMessage(
			request.Context(),
			request,
			identity,
			messageType == websocket.TextMessage,
			message,
		)
		if protocolErr != nil {
			handler.logger.WarnContext(request.Context(), "handle websocket client message failed", "error", protocolErr)
			if len(responseMessage) == 0 {
				responseMessage = []byte(`{"type":"error","code":"event_rejected","reason":"event rejected","message":"event rejected"}`)
			}
		}
		if len(responseMessage) > 0 {
			select {
			case serverMessages <- responseMessage:
			case <-writerDone:
				return
			}
		}
	}
}

func (handler *Handler) writePump(
	ctx context.Context,
	connection *websocket.Conn,
	events <-chan event.Envelope,
	serverMessages <-chan []byte,
	stop <-chan struct{},
	done chan<- struct{},
	closeConnection func(),
	stats *connectionWriteStats,
	poolGate *driverPoolGate,
) {
	defer close(done)
	defer closeConnection()

	ticker := time.NewTicker(_pingPeriod)
	defer ticker.Stop()
	for {
		if ctx.Err() != nil {
			return
		}
		select {
		case <-ctx.Done():
			return
		case <-stop:
			return
		case envelope, ok := <-events:
			if !ok {
				return
			}
			if poolGate != nil && poolGate.gates(envelope) {
				deliver, keepOpen := poolGate.allow(ctx)
				if !keepOpen {
					return
				}
				if !deliver {
					continue
				}
			}
			// The hub shares one encoding per event among all of this
			// handler's sockets.
			message, err := envelope.EncodeOnce(handler, handler.encodeEnvelope)
			if err != nil {
				handler.logger.Warn("encode websocket event failed", "error", err, "event_type", envelope.Type)
				continue
			}
			if len(message) == 0 {
				continue
			}
			if err := connection.SetWriteDeadline(connectionDeadline(ctx, _writeWait)); err != nil {
				return
			}
			if err := connection.WriteMessage(websocket.TextMessage, message); err != nil {
				return
			}
			if stats != nil {
				stats.eventsSent++
			}
		case message := <-serverMessages:
			if err := connection.SetWriteDeadline(connectionDeadline(ctx, _writeWait)); err != nil {
				return
			}
			if err := connection.WriteMessage(websocket.TextMessage, message); err != nil {
				return
			}
		case <-ticker.C:
			if err := connection.SetWriteDeadline(connectionDeadline(ctx, _writeWait)); err != nil {
				return
			}
			if err := connection.WriteMessage(websocket.PingMessage, nil); err != nil {
				return
			}
			if stats != nil {
				stats.pingsSent++
			}
		}
	}
}

func (handler *Handler) encodeEnvelope(envelope event.Envelope) ([]byte, error) {
	if handler.protocol == nil {
		return envelope.Encode()
	}
	return handler.protocol.EncodeEnvelope(envelope)
}

// writePump owns these counters; ServeHTTP reads them after writerDone closes.
type connectionWriteStats struct {
	eventsSent int
	pingsSent  int
}

func topicsForIdentity(identity security.Identity) ([]string, error) {
	switch identity.Role {
	case "driver":
		topic, err := event.DriverTopic(identity.Subject)
		if err != nil {
			return nil, err
		}
		return []string{topic, event.DriverPoolTopic}, nil
	case "passenger":
		topic, err := event.PassengerTopic(identity.Subject)
		return []string{topic}, err
	default:
		return nil, errors.New("unsupported realtime role")
	}
}

// Socket liveness cannot extend a connection beyond its authentication deadline.
func connectionDeadline(ctx context.Context, timeout time.Duration) time.Time {
	deadline := time.Now().Add(timeout)
	if expires, ok := ctx.Deadline(); ok && expires.Before(deadline) {
		return expires
	}
	return deadline
}
