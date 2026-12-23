package email_test

import (
	"bufio"
	"bytes"
	"context"
	"errors"
	"io"
	"mime"
	"mime/multipart"
	"mime/quotedprintable"
	"net"
	stdmail "net/mail"
	"net/textproto"
	"strings"
	"sync"
	"testing"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/adapter/email"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/resilience"
	mail "github.com/wneessen/go-mail"
)

func TestMailConfigRequiresCredentials(t *testing.T) {
	err := (email.Config{}).Validate()
	if !errors.Is(err, email.ErrNotConfigured) {
		t.Fatalf("expected ErrNotConfigured, got %v", err)
	}
}

func TestMailConfigRejectsPartialSettings(t *testing.T) {
	err := (email.Config{Host: "mail.example.test"}).Validate()
	if !errors.Is(err, email.ErrInvalidConfig) {
		t.Fatalf("expected ErrInvalidConfig, got %v", err)
	}
}

func TestMailConfigRejectsInvalidFromAndHELO(t *testing.T) {
	tests := []struct {
		name   string
		mutate func(*email.Config)
	}{
		{
			name:   "missing domain in from",
			mutate: func(cfg *email.Config) { cfg.From = "not-an-email" },
		},
		{
			name:   "local-only domain in from",
			mutate: func(cfg *email.Config) { cfg.From = "noreply@localhost" },
		},
		{
			name:   "unqualified container hostname in helo",
			mutate: func(cfg *email.Config) { cfg.HELO = "a1b2c3d4e5f6" },
		},
		{
			name:   "localdomain suffix in helo",
			mutate: func(cfg *email.Config) { cfg.HELO = "host.localdomain" },
		},
		{
			name:   "newline in subject",
			mutate: func(cfg *email.Config) { cfg.Subject = "Code\r\nBcc: evil@example.test" },
		},
		{
			name:   "newline in from name",
			mutate: func(cfg *email.Config) { cfg.FromName = "DriveApp\nSpoof" },
		},
	}

	for _, tt := range tests {
		t.Run(tt.name, func(t *testing.T) {
			cfg := validMailConfig()
			tt.mutate(&cfg)
			if err := cfg.Validate(); !errors.Is(err, email.ErrInvalidConfig) {
				t.Fatalf("Validate() error = %v, want ErrInvalidConfig", err)
			}
		})
	}
}

func TestMailGatewayBuildsVerificationDelivery(t *testing.T) {
	config := validMailConfig()
	var gotRecipient, gotSubject, gotBody string
	gateway := email.NewMailGateway(
		config,
		email.WithDelivery(func(
			_ context.Context,
			_ email.Config,
			recipient string,
			subject string,
			body string,
		) error {
			gotRecipient, gotSubject, gotBody = recipient, subject, body
			return nil
		}),
	)

	if err := gateway.Send(context.Background(), " passenger@example.test ", "123456"); err != nil {
		t.Fatalf("send returned error: %v", err)
	}
	if gotRecipient != "passenger@example.test" || gotSubject != config.Subject {
		t.Fatalf("delivery headers = %q, %q", gotRecipient, gotSubject)
	}
	if !strings.Contains(gotBody, "\n\n123456\n\n") {
		t.Errorf("verification body missing isolated code: %q", gotBody)
	}
	if !strings.Contains(gotBody, "expires in 10 minutes") {
		t.Errorf("verification body missing expiry note: %q", gotBody)
	}
	if !strings.Contains(gotBody, "safely ignore this email") {
		t.Errorf("verification body missing security notice: %q", gotBody)
	}
}

func TestMailGatewaySendsRFCCompliantVerificationOverSMTP(t *testing.T) {
	server := startFakeSMTPServer(t)
	config := email.Config{
		Host:     "127.0.0.1",
		Port:     server.port,
		Username: "noreply@example.test",
		Password: "secret",
		From:     "noreply@example.test",
		FromName: "DriveApp",
		Subject:  "DriveApp verification code",
		Security: "none",
		Timeout:  5 * time.Second,
	}
	gateway := email.NewMailGateway(config)

	if err := gateway.Send(t.Context(), "passenger@recipient.test", "481516"); err != nil {
		t.Fatalf("Send() error = %v", err)
	}
	if err := gateway.Send(t.Context(), "passenger@recipient.test", "992011"); err != nil {
		t.Fatalf("second Send() error = %v", err)
	}

	deliveries := server.deliveries()
	if len(deliveries) != 2 {
		t.Fatalf("captured %d SMTP deliveries, want 2", len(deliveries))
	}

	first := deliveries[0]
	if !strings.Contains(first.helo, ".") || strings.HasSuffix(first.helo, ".localdomain") {
		t.Errorf("EHLO = %q, want valid FQDN", first.helo)
	}
	if first.mailFrom != "<noreply@example.test>" {
		t.Errorf("MAIL FROM = %q, want <noreply@example.test>", first.mailFrom)
	}
	if len(first.rcptTo) != 1 || first.rcptTo[0] != "<passenger@recipient.test>" {
		t.Errorf("RCPT TO = %v, want [<passenger@recipient.test>]", first.rcptTo)
	}

	parsedFirst := parseCapturedMessage(t, first.data)
	parsedSecond := parseCapturedMessage(t, deliveries[1].data)

	msgID1 := parsedFirst.Header.Get("Message-ID")
	msgID2 := parsedSecond.Header.Get("Message-ID")
	if !strings.HasPrefix(msgID1, "<") || !strings.HasSuffix(msgID1, "@example.test>") {
		t.Errorf("Message-ID = %q, want <unique@example.test>", msgID1)
	}
	if msgID1 == msgID2 {
		t.Errorf("consecutive deliveries reused Message-ID %q", msgID1)
	}

	if _, err := parsedFirst.Header.Date(); err != nil {
		t.Errorf("Date header invalid: %v (raw=%q)", err, parsedFirst.Header.Get("Date"))
	}
	if got := parsedFirst.Header.Get("From"); got != `"DriveApp" <noreply@example.test>` {
		t.Errorf("From = %q", got)
	}
	if got := parsedFirst.Header.Get("To"); got != "<passenger@recipient.test>" {
		t.Errorf("To = %q", got)
	}
	if got := parsedFirst.Header.Get("MIME-Version"); got != "1.0" {
		t.Errorf("MIME-Version = %q, want 1.0", got)
	}
	if got := parsedFirst.Header.Get("Auto-Submitted"); got != "auto-generated" {
		t.Errorf("Auto-Submitted = %q, want auto-generated", got)
	}
	if got := parsedFirst.Header.Get("X-Auto-Response-Suppress"); got != "OOF, AutoReply" {
		t.Errorf("X-Auto-Response-Suppress = %q, want OOF, AutoReply", got)
	}
	if ua := parsedFirst.Header.Get("User-Agent"); ua != "" {
		t.Errorf("User-Agent = %q, want omitted", ua)
	}
	if xm := parsedFirst.Header.Get("X-Mailer"); xm != "" {
		t.Errorf("X-Mailer = %q, want omitted", xm)
	}
	if prec := parsedFirst.Header.Get("Precedence"); prec != "" {
		t.Errorf("Precedence = %q, want omitted", prec)
	}

	parts := readAlternativeParts(t, parsedFirst)
	if !strings.Contains(parts["text/plain"], "\r\n\r\n481516\r\n\r\n") {
		t.Errorf("text/plain part missing verification code: %q", parts["text/plain"])
	}
	if !strings.Contains(parts["text/html"], ">481516<") {
		t.Errorf("text/html part missing verification code: %q", parts["text/html"])
	}
}

func TestMailGatewayUsesConfiguredHELOAndEscapesEmailChangeHTML(t *testing.T) {
	server := startFakeSMTPServer(t)
	config := email.Config{
		Host:     "127.0.0.1",
		Port:     server.port,
		Username: "noreply@example.test",
		Password: "secret",
		From:     "noreply@example.test",
		FromName: `DriveApp "Support"`,
		Subject:  "DriveApp verification code",
		HELO:     "mail.driveapp.test",
		Security: "none",
		Timeout:  5 * time.Second,
	}
	gateway := email.NewMailGateway(config)

	if err := gateway.NotifyEmailChanged(t.Context(), "old@recipient.test", "new+tag@recipient.test"); err != nil {
		t.Fatalf("NotifyEmailChanged() error = %v", err)
	}

	deliveries := server.deliveries()
	if len(deliveries) != 1 {
		t.Fatalf("captured %d SMTP deliveries, want 1", len(deliveries))
	}
	delivery := deliveries[0]
	if delivery.helo != "mail.driveapp.test" {
		t.Errorf("EHLO = %q, want mail.driveapp.test", delivery.helo)
	}
	if len(delivery.rcptTo) != 1 || delivery.rcptTo[0] != "<old@recipient.test>" {
		t.Errorf("RCPT TO = %v, want [<old@recipient.test>]", delivery.rcptTo)
	}

	parsed := parseCapturedMessage(t, delivery.data)
	parts := readAlternativeParts(t, parsed)
	if !strings.Contains(parts["text/plain"], "new+tag@recipient.test") {
		t.Errorf("text/plain missing new email: %q", parts["text/plain"])
	}
	if !strings.Contains(parts["text/html"], `DriveApp &#34;Support&#34;`) {
		t.Errorf("text/html did not escape FromName quotes: %q", parts["text/html"])
	}
	if !strings.Contains(parts["text/html"], "new+tag@recipient.test") {
		t.Errorf("text/html missing new email: %q", parts["text/html"])
	}
}

func TestMailGatewayHonorsCanceledContext(t *testing.T) {
	called := false
	gateway := email.NewMailGateway(
		validMailConfig(),
		email.WithDelivery(func(
			context.Context,
			email.Config,
			string,
			string,
			string,
		) error {
			called = true
			return nil
		}),
	)
	ctx, cancel := context.WithCancel(context.Background())
	cancel()

	err := gateway.Send(ctx, "passenger@example.test", "123456")
	if !errors.Is(err, context.Canceled) {
		t.Fatalf("expected context cancellation, got %v", err)
	}
	if called {
		t.Fatal("delivery should not run for a canceled context")
	}
}

func TestMailGatewayRejectsEmptyRecipient(t *testing.T) {
	gateway := email.NewMailGateway(
		validMailConfig(),
		email.WithDelivery(func(
			context.Context,
			email.Config,
			string,
			string,
			string,
		) error {
			t.Fatal("delivery should not run for an empty recipient")
			return nil
		}),
	)
	if err := gateway.Send(context.Background(), " ", "123456"); !errors.Is(err, email.ErrInvalidConfig) {
		t.Fatalf("expected ErrInvalidConfig, got %v", err)
	}
}

func TestMailGatewayOpensCircuitAfterDeliveryFailures(t *testing.T) {
	calls := 0
	gateway := email.NewMailGateway(
		validMailConfig(),
		email.WithDelivery(func(
			context.Context,
			email.Config,
			string,
			string,
			string,
		) error {
			calls++
			return errors.New("mail provider unavailable")
		}),
	)
	for range 3 {
		if err := gateway.Send(context.Background(), "passenger@example.test", "123456"); err == nil {
			t.Fatal("expected delivery failure")
		}
	}
	err := gateway.Send(
		context.Background(),
		"passenger@example.test",
		"123456",
	)
	if !errors.Is(err, resilience.ErrCircuitOpen) {
		t.Fatalf("fourth send error = %v, want circuit open", err)
	}
	if calls != 3 {
		t.Fatalf("delivery calls = %d, want 3", calls)
	}
}

func TestMailGatewayDoesNotOpenCircuitOnPermanentRecipientErrors(t *testing.T) {
	calls := 0
	gateway := email.NewMailGateway(
		validMailConfig(),
		email.WithDelivery(func(
			_ context.Context,
			_ email.Config,
			recipient string,
			_ string,
			_ string,
		) error {
			calls++
			switch recipient {
			case "bad-proto@example.test":
				return &textproto.Error{Code: 550, Msg: "5.1.1 user unknown"}
			case "bad-rcpt@example.test":
				return &mail.SendError{Reason: mail.ErrSMTPRcptTo}
			default:
				return nil
			}
		}),
	)

	for range 3 {
		err := gateway.Send(context.Background(), "bad-proto@example.test", "123456")
		if err == nil || errors.Is(err, resilience.ErrCircuitOpen) {
			t.Fatalf("550 recipient error = %v, want non-circuit error", err)
		}
	}
	for range 2 {
		err := gateway.Send(context.Background(), "bad-rcpt@example.test", "123456")
		if err == nil || errors.Is(err, resilience.ErrCircuitOpen) {
			t.Fatalf("RCPT TO error = %v, want non-circuit error", err)
		}
	}
	if err := gateway.Send(context.Background(), "valid@example.test", "123456"); err != nil {
		t.Fatalf("valid recipient after permanent recipient rejections failed: %v", err)
	}
	if calls != 6 {
		t.Fatalf("delivery calls = %d, want 6", calls)
	}
}

func validMailConfig() email.Config {
	return email.Config{
		Host: "mail.example.test", Port: 587, Username: "mailer", Password: "secret",
		From: "noreply@example.test", FromName: "DriveApp", Subject: "Verification code",
		Security: "starttls", Timeout: 10 * time.Second,
	}
}

type capturedSMTPDelivery struct {
	helo     string
	mailFrom string
	rcptTo   []string
	data     []byte
}

type fakeSMTPServer struct {
	listener net.Listener
	port     int

	mu       sync.Mutex
	captured []capturedSMTPDelivery
	wg       sync.WaitGroup
}

func startFakeSMTPServer(t *testing.T) *fakeSMTPServer {
	t.Helper()
	listener, err := net.Listen("tcp", "127.0.0.1:0")
	if err != nil {
		t.Fatalf("listen fake smtp: %v", err)
	}
	tcpAddr := listener.Addr().(*net.TCPAddr)
	server := &fakeSMTPServer{
		listener: listener,
		port:     tcpAddr.Port,
	}
	server.wg.Add(1)
	go server.acceptLoop()
	t.Cleanup(func() {
		_ = listener.Close()
		server.wg.Wait()
	})
	return server
}

func (server *fakeSMTPServer) acceptLoop() {
	defer server.wg.Done()
	for {
		conn, err := server.listener.Accept()
		if err != nil {
			return
		}
		server.wg.Add(1)
		go server.handleConn(conn)
	}
}

func (server *fakeSMTPServer) handleConn(conn net.Conn) {
	defer server.wg.Done()
	defer func() { _ = conn.Close() }()
	_ = conn.SetDeadline(time.Now().Add(5 * time.Second))

	reader := bufio.NewReader(conn)
	writeLine := func(line string) error {
		_, err := io.WriteString(conn, line+"\r\n")
		return err
	}

	if err := writeLine("220 fake-smtp.test ESMTP"); err != nil {
		return
	}

	var current capturedSMTPDelivery
	for {
		line, err := reader.ReadString('\n')
		if err != nil {
			return
		}
		trimmed := strings.TrimRight(line, "\r\n")
		upper := strings.ToUpper(trimmed)

		switch {
		case strings.HasPrefix(upper, "EHLO "):
			current.helo = strings.TrimSpace(trimmed[5:])
			_ = writeLine("250-fake-smtp.test")
			_ = writeLine("250 AUTH PLAIN")
		case strings.HasPrefix(upper, "HELO "):
			current.helo = strings.TrimSpace(trimmed[5:])
			_ = writeLine("250 fake-smtp.test")
		case strings.HasPrefix(upper, "AUTH "):
			_ = writeLine("235 2.7.0 Authentication successful")
		case strings.HasPrefix(upper, "MAIL FROM:"):
			addr := strings.TrimSpace(trimmed[len("MAIL FROM:"):])
			if cut, _, ok := strings.Cut(addr, " "); ok {
				addr = cut
			}
			current.mailFrom = addr
			_ = writeLine("250 2.1.0 OK")
		case strings.HasPrefix(upper, "RCPT TO:"):
			addr := strings.TrimSpace(trimmed[len("RCPT TO:"):])
			if cut, _, ok := strings.Cut(addr, " "); ok {
				addr = cut
			}
			current.rcptTo = append(current.rcptTo, addr)
			_ = writeLine("250 2.1.5 OK")
		case upper == "DATA":
			if err := writeLine("354 End data with <CR><LF>.<CR><LF>"); err != nil {
				return
			}
			var payload bytes.Buffer
			for {
				dataLine, readErr := reader.ReadString('\n')
				if readErr != nil {
					return
				}
				if dataLine == ".\r\n" || dataLine == ".\n" {
					break
				}
				if strings.HasPrefix(dataLine, "..") {
					dataLine = dataLine[1:]
				}
				payload.WriteString(dataLine)
			}
			current.data = payload.Bytes()
			server.mu.Lock()
			server.captured = append(server.captured, current)
			server.mu.Unlock()
			current = capturedSMTPDelivery{helo: current.helo}
			_ = writeLine("250 2.0.0 OK")
		case upper == "NOOP", upper == "RSET":
			_ = writeLine("250 OK")
		case upper == "QUIT":
			_ = writeLine("221 Bye")
			return
		default:
			_ = writeLine("250 OK")
		}
	}
}

func (server *fakeSMTPServer) deliveries() []capturedSMTPDelivery {
	server.mu.Lock()
	defer server.mu.Unlock()
	out := make([]capturedSMTPDelivery, len(server.captured))
	copy(out, server.captured)
	return out
}

func parseCapturedMessage(t *testing.T, raw []byte) *stdmail.Message {
	t.Helper()
	parsed, err := stdmail.ReadMessage(bytes.NewReader(raw))
	if err != nil {
		t.Fatalf("parse RFC 5322 message: %v\nraw:\n%s", err, string(raw))
	}
	return parsed
}

func readAlternativeParts(t *testing.T, message *stdmail.Message) map[string]string {
	t.Helper()
	mediaType, params, err := mime.ParseMediaType(message.Header.Get("Content-Type"))
	if err != nil {
		t.Fatalf("parse Content-Type: %v", err)
	}
	if mediaType != "multipart/alternative" {
		t.Fatalf("Content-Type media type = %q, want multipart/alternative", mediaType)
	}
	parts := make(map[string]string)
	reader := multipart.NewReader(message.Body, params["boundary"])
	for {
		part, err := reader.NextPart()
		if errors.Is(err, io.EOF) {
			break
		}
		if err != nil {
			t.Fatalf("read MIME part: %v", err)
		}
		partType, _, err := mime.ParseMediaType(part.Header.Get("Content-Type"))
		if err != nil {
			t.Fatalf("parse part Content-Type: %v", err)
		}
		var bodyReader io.Reader = part
		if strings.EqualFold(part.Header.Get("Content-Transfer-Encoding"), "quoted-printable") {
			bodyReader = quotedprintable.NewReader(part)
		}
		content, err := io.ReadAll(bodyReader)
		if err != nil {
			t.Fatalf("read part %q: %v", partType, err)
		}
		parts[partType] = string(content)
	}
	if len(parts) != 2 {
		t.Fatalf("multipart/alternative parts = %d, want 2 (text/plain and text/html)", len(parts))
	}
	return parts
}

func TestMailGatewayTellsADriverTheRegistrationIsApproved(t *testing.T) {
	server := startFakeSMTPServer(t)
	gateway := email.NewMailGateway(email.Config{
		Host:     "127.0.0.1",
		Port:     server.port,
		Username: "noreply@example.test",
		Password: "secret",
		From:     "noreply@example.test",
		FromName: "RideCo",
		Subject:  "Verification code",
		HELO:     "mail.example.test",
		Security: "none",
		Timeout:  5 * time.Second,
	})

	if err := gateway.NotifyDriverApproved(t.Context(), "juan@recipient.test", "Juan <D.> Cruz"); err != nil {
		t.Fatalf("NotifyDriverApproved() error = %v", err)
	}
	if err := gateway.NotifyDriverApproved(t.Context(), " ", "Juan"); !errors.Is(err, email.ErrInvalidConfig) {
		t.Fatalf("empty recipient error = %v, want ErrInvalidConfig", err)
	}

	deliveries := server.deliveries()
	if len(deliveries) != 1 || len(deliveries[0].rcptTo) != 1 || deliveries[0].rcptTo[0] != "<juan@recipient.test>" {
		t.Fatalf("deliveries = %+v, want one to the driver", deliveries)
	}
	parsed := parseCapturedMessage(t, deliveries[0].data)
	if subject := parsed.Header.Get("Subject"); subject != "You are approved to drive with RideCo" {
		t.Errorf("subject = %q", subject)
	}
	parts := readAlternativeParts(t, parsed)
	for part, greeting := range map[string]string{
		"text/plain": "Hi Juan <D.> Cruz,", "text/html": "Hi Juan &lt;D.&gt; Cruz,",
	} {
		if body := parts[part]; !strings.Contains(body, greeting) || !strings.Contains(body, "Your driver registration is approved.") {
			t.Errorf("%s body = %q", part, body)
		}
	}
}
