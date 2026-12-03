package email

import (
	"context"
	"errors"
	"fmt"
	"net/textproto"
	"strings"
	"time"

	authports "github.com/Easy-Bao/DrivingApp/server/internal/modules/auth/app"
	"github.com/Easy-Bao/DrivingApp/server/internal/platform/resilience"
	mail "github.com/wneessen/go-mail"
)

type Delivery func(
	context.Context,
	Config,
	string,
	string,
	string,
) error

type MailGatewayOption func(*MailGateway)

type MailGateway struct {
	config  Config
	deliver Delivery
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
			gateway.deliver = deliver
		}
	}
}

func newMailGateway(config Config) *MailGateway {
	return &MailGateway{
		config:  config,
		deliver: deliverWithGoMail,
		breaker: resilience.NewCircuitBreaker(resilience.CircuitBreakerConfig{
			FailureThreshold: 3,
			ResetAfter:       30 * time.Second,
		}),
	}
}

// Ready reports a configuration problem without contacting the mail server.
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
	if err := gateway.breaker.Do(ctx, func(ctx context.Context) error {
		err := gateway.deliver(
			ctx,
			gateway.config,
			recipient,
			gateway.config.Subject,
			verificationBody(code),
		)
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
	const subject = "Your DriveApp email address changed"
	body := fmt.Sprintf(
		"The email address for your DriveApp account was changed to %s.\n\n"+
			"If you did not make this change, reset your password and contact support.",
		newEmail,
	)
	if err := gateway.breaker.Do(ctx, func(ctx context.Context) error {
		err := gateway.deliver(ctx, gateway.config, previousEmail, subject, body)
		if isPermanentRecipientError(err) {
			return resilience.NonTripError{Err: err}
		}
		return err
	}); err != nil {
		return fmt.Errorf("send email change notification: %w", err)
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
	recipient string,
	subject string,
	body string,
) error {
	client, err := mail.NewClient(config.Host, clientOptions(config)...)
	if err != nil {
		return fmt.Errorf("create mail client: %w", err)
	}

	message := mail.NewMsg()
	if config.FromName == "" {
		err = message.From(config.From)
	} else {
		err = message.FromFormat(config.FromName, config.From)
	}
	if err != nil {
		return fmt.Errorf("set mail sender: %w", err)
	}
	if err := message.To(recipient); err != nil {
		return resilience.NonTripError{Err: fmt.Errorf("set mail recipient: %w", err)}
	}
	message.Subject(subject)
	message.SetBodyString(mail.TypeTextPlain, body)

	if err := client.DialAndSendWithContext(ctx, message); err != nil {
		return fmt.Errorf("deliver mail: %w", err)
	}
	return nil
}

func clientOptions(config Config) []mail.Option {
	options := []mail.Option{
		mail.WithPort(config.Port),
		mail.WithTimeout(config.Timeout),
		mail.WithSMTPAuth(mail.SMTPAuthPlain),
		mail.WithUsername(config.Username),
		mail.WithPassword(config.Password),
	}
	switch config.Security {
	case _securitySSL:
		options = append(options, mail.WithSSL())
	case _securityNone:
		options = append(options, mail.WithTLSPolicy(mail.NoTLS))
	default:
		options = append(options, mail.WithTLSPortPolicy(mail.TLSMandatory))
	}
	return options
}
