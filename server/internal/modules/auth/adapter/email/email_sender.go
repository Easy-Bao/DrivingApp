package email

import (
	"context"
	"crypto/rand"
	"encoding/hex"
	"errors"
	"fmt"
	stdmail "net/mail"
	"net/textproto"
	"os"
	"strings"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/resilience"
	mail "github.com/wneessen/go-mail"
)

const _headerAutoSubmitted mail.Header = "Auto-Submitted"

const (
	_autoSubmittedGenerated    = "auto-generated"
	_autoResponseSuppressValue = "OOF, AutoReply"
	_messageIDRandomBytes      = 16
)

type Delivery func(
	context.Context,
	Config,
	string,
	string,
	string,
) error

type outboundMessage struct {
	recipient string
	subject   string
	textBody  string
	htmlBody  string
}

type messageDelivery func(context.Context, Config, outboundMessage) error

type MailGatewayOption func(*MailGateway)

type MailGateway struct {
	config  Config
	deliver messageDelivery
	breaker *resilience.CircuitBreaker
}

var _ authports.OTPSender = (*MailGateway)(nil)
var _ authports.EmailChangeNotifier = (*MailGateway)(nil)

func NewMailGateway(config Config, options ...MailGatewayOption) *MailGateway {
	gateway := newMailGateway(config)
	for _, option := range options {
		if option != nil {
			option(gateway)
		}
	}
	return gateway
}

func WithDelivery(deliver Delivery) MailGatewayOption {
	return func(gateway *MailGateway) {
		if deliver != nil {
			gateway.deliver = func(ctx context.Context, config Config, message outboundMessage) error {
				return deliver(ctx, config, message.recipient, message.subject, message.textBody)
			}
		}
	}
}

func newMailGateway(config Config) *MailGateway {
	return &MailGateway{
		config:  config,
		deliver: deliverWithGoMail,
		breaker: resilience.NewCircuitBreaker(resilience.CircuitBreakerConfig{
			Name:             "mail",
			FailureThreshold: 3,
			ResetAfter:       30 * time.Second,
		}),
	}
}

func (gateway *MailGateway) Ready() error {
	if gateway == nil || gateway.deliver == nil || gateway.breaker == nil {
		return fmt.Errorf("%w: mail gateway is not configured", ErrInvalidConfig)
	}
	if err := gateway.config.Validate(); err != nil {
		return fmt.Errorf("validate mail gateway configuration: %w", err)
	}
	return nil
}

func (gateway *MailGateway) Send(ctx context.Context, recipient, code string) error {
	if gateway == nil || gateway.deliver == nil || gateway.breaker == nil {
		return fmt.Errorf("%w: mail gateway is not configured", ErrInvalidConfig)
	}
	if err := gateway.config.Validate(); err != nil {
		return fmt.Errorf("validate mail gateway configuration: %w", err)
	}
	if ctx == nil {
		return errors.New("mail delivery context is nil")
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	recipient = strings.TrimSpace(recipient)
	if recipient == "" {
		return fmt.Errorf("%w: recipient is empty", ErrInvalidConfig)
	}
	outbound := outboundMessage{
		recipient: recipient,
		subject:   gateway.config.Subject,
		textBody:  verificationTextBody(gateway.config.FromName, code),
		htmlBody:  verificationHTMLBody(gateway.config.FromName, code),
	}
	if err := gateway.breaker.Do(ctx, func(ctx context.Context) error {
		err := gateway.deliver(ctx, gateway.config, outbound)
		if isPermanentRecipientError(err) {
			return resilience.NonTripError{Err: err}
		}
		return err
	}); err != nil {
		return fmt.Errorf("send verification email: %w", err)
	}
	return nil
}

func (gateway *MailGateway) NotifyEmailChanged(ctx context.Context, previousEmail, newEmail string) error {
	if gateway == nil || gateway.deliver == nil || gateway.breaker == nil {
		return fmt.Errorf("%w: mail gateway is not configured", ErrInvalidConfig)
	}
	if err := gateway.config.Validate(); err != nil {
		return fmt.Errorf("validate mail gateway configuration: %w", err)
	}
	if ctx == nil {
		return errors.New("mail delivery context is nil")
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	previousEmail = strings.TrimSpace(previousEmail)
	newEmail = strings.TrimSpace(newEmail)
	if previousEmail == "" || newEmail == "" {
		return fmt.Errorf("%w: email change notification address is empty", ErrInvalidConfig)
	}
	outbound := outboundMessage{
		recipient: previousEmail,
		subject:   emailChangedSubject(gateway.config.FromName),
		textBody:  emailChangedTextBody(gateway.config.FromName, newEmail),
		htmlBody:  emailChangedHTMLBody(gateway.config.FromName, newEmail),
	}
	if err := gateway.breaker.Do(ctx, func(ctx context.Context) error {
		err := gateway.deliver(ctx, gateway.config, outbound)
		if isPermanentRecipientError(err) {
			return resilience.NonTripError{Err: err}
		}
		return err
	}); err != nil {
		return fmt.Errorf("send email change notification: %w", err)
	}
	return nil
}

func (gateway *MailGateway) NotifyDriverApproved(ctx context.Context, recipient, name string) error {
	if err := gateway.Ready(); err != nil {
		return err
	}
	if ctx == nil {
		return errors.New("mail delivery context is nil")
	}
	if err := ctx.Err(); err != nil {
		return err
	}
	recipient = strings.TrimSpace(recipient)
	if recipient == "" {
		return fmt.Errorf("%w: recipient is empty", ErrInvalidConfig)
	}
	outbound := outboundMessage{
		recipient: recipient,
		subject:   driverApprovedSubject(gateway.config.FromName),
		textBody:  driverApprovedTextBody(gateway.config.FromName, name),
		htmlBody:  driverApprovedHTMLBody(gateway.config.FromName, name),
	}
	if err := gateway.breaker.Do(ctx, func(ctx context.Context) error {
		err := gateway.deliver(ctx, gateway.config, outbound)
		if isPermanentRecipientError(err) {
			return resilience.NonTripError{Err: err}
		}
		return err
	}); err != nil {
		return fmt.Errorf("send driver approval email: %w", err)
	}
	return nil
}

func isPermanentRecipientError(err error) bool {
	if err == nil {
		return false
	}
	if sendErr, ok := errors.AsType[*mail.SendError](err); ok && !sendErr.IsTemp() {
		switch sendErr.Reason {
		case mail.ErrSMTPRcptTo, mail.ErrGetRcpts:
			return true
		}
		switch sendErr.ErrorCode() {
		case 550, 551, 553:
			if sendErr.Reason != mail.ErrSMTPMailFrom {
				return true
			}
		}
	}
	if protoErr, ok := errors.AsType[*textproto.Error](err); ok {
		switch protoErr.Code {
		case 550, 551, 553:
			return true
		}
	}
	return false
}

func deliverWithGoMail(
	ctx context.Context,
	config Config,
	outbound outboundMessage,
) error {
	message, fromDomain, err := buildGoMailMessage(config, outbound)
	if err != nil {
		return err
	}
	helo := resolveHELO(config, fromDomain, os.Hostname)
	client, err := mail.NewClient(strings.TrimSpace(config.Host), clientOptions(config, helo)...)
	if err != nil {
		return fmt.Errorf("create mail client: %w", err)
	}
	if err := client.DialAndSendWithContext(ctx, message); err != nil {
		return fmt.Errorf("deliver mail: %w", err)
	}
	return nil
}

func buildGoMailMessage(config Config, outbound outboundMessage) (*mail.Msg, string, error) {
	parsedFrom, fromDomain, err := parseSenderAddress(config.From)
	if err != nil {
		return nil, "", fmt.Errorf("parse mail sender: %w", err)
	}
	messageID, err := generateMessageID(fromDomain)
	if err != nil {
		return nil, "", fmt.Errorf("generate message id: %w", err)
	}

	message := mail.NewMsg(mail.WithNoDefaultUserAgent())
	if err := message.EnvelopeFrom(parsedFrom.Address); err != nil {
		return nil, "", fmt.Errorf("set mail envelope sender: %w", err)
	}
	displayName := strings.TrimSpace(config.FromName)
	if displayName == "" {
		displayName = strings.TrimSpace(parsedFrom.Name)
	}
	message.FromMailAddress(&stdmail.Address{
		Name:    displayName,
		Address: parsedFrom.Address,
	})
	if err := message.To(outbound.recipient); err != nil {
		return nil, "", resilience.NonTripError{Err: fmt.Errorf("set mail recipient: %w", err)}
	}
	message.Subject(outbound.subject)
	message.SetDateWithValue(time.Now().UTC())
	message.SetMessageIDWithValue(messageID)
	message.SetGenHeader(_headerAutoSubmitted, _autoSubmittedGenerated)
	message.SetGenHeader(mail.HeaderXAutoResponseSuppress, _autoResponseSuppressValue)
	message.SetBodyString(mail.TypeTextPlain, outbound.textBody)
	if outbound.htmlBody != "" {
		message.AddAlternativeString(mail.TypeTextHTML, outbound.htmlBody)
	}
	return message, fromDomain, nil
}

func generateMessageID(domain string) (string, error) {
	token := make([]byte, _messageIDRandomBytes)
	if _, err := rand.Read(token); err != nil {
		return "", err
	}
	return fmt.Sprintf("%d.%s@%s", time.Now().UTC().UnixNano(), hex.EncodeToString(token), domain), nil
}

func resolveHELO(config Config, fromDomain string, hostname func() (string, error)) string {
	if helo := strings.TrimSpace(config.HELO); helo != "" {
		return strings.ToLower(helo)
	}
	if hostname != nil {
		if host, err := hostname(); err == nil && isValidFQDN(host) {
			return strings.ToLower(strings.TrimSpace(host))
		}
	}
	return fromDomain
}

func clientOptions(config Config, helo string) []mail.Option {
	authType := mail.SMTPAuthAutoDiscover
	if config.Security == _securityNone {
		authType = mail.SMTPAuthPlain
	}
	options := []mail.Option{
		mail.WithPort(config.Port),
		mail.WithTimeout(config.Timeout),
		mail.WithSMTPAuth(authType),
		mail.WithUsername(config.Username),
		mail.WithPassword(config.Password),
	}
	if helo != "" {
		options = append(options, mail.WithHELO(helo))
	}
	switch config.Security {
	case _securitySSL:
		options = append(options, mail.WithSSL())
	case _securityNone:
		options = append(options, mail.WithTLSPolicy(mail.NoTLS))
	default:
		options = append(options, mail.WithTLSPolicy(mail.TLSMandatory))
	}
	return options
}
