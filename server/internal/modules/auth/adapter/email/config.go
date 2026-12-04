package email

import (
	"errors"
	"fmt"
	stdmail "net/mail"
	"strings"
	"time"
)

const (
	_securityStartTLS = "starttls"
	_securitySSL      = "ssl"
	_securityNone     = "none"
)

var (
	ErrNotConfigured = errors.New("mail is not configured")
	ErrInvalidConfig = errors.New("invalid mail configuration")
)

type Config struct {
	Host     string
	Port     int
	Username string
	Password string
	From     string
	FromName string
	Subject  string
	HELO     string
	Security string
	Timeout  time.Duration
}

func (config Config) Validate() error {
	missing := make([]string, 0, 5)
	if config.Host == "" {
		missing = append(missing, "MAIL_HOST")
	}
	if config.Username == "" {
		missing = append(missing, "MAIL_USERNAME")
	}
	if config.Password == "" {
		missing = append(missing, "MAIL_PASSWORD")
	}
	if config.From == "" {
		missing = append(missing, "MAIL_FROM")
	}
	if len(missing) == 4 {
		return fmt.Errorf("%w: missing %s", ErrNotConfigured, strings.Join(missing, ", "))
	}
	if len(missing) > 0 {
		return fmt.Errorf("%w: incomplete settings; missing %s", ErrInvalidConfig, strings.Join(missing, ", "))
	}
	if err := config.ValidateSettings(); err != nil {
		return err
	}
	if config.Port < 1 || config.Port > 65535 {
		return fmt.Errorf("%w: MAIL_PORT must be between 1 and 65535", ErrInvalidConfig)
	}
	if _, _, err := parseSenderAddress(config.From); err != nil {
		return fmt.Errorf("%w: MAIL_FROM must be a valid email address with a domain: %v", ErrInvalidConfig, err)
	}
	return nil
}

func (config Config) ValidateSettings() error {
	if config.Port < 0 || config.Port > 65535 {
		return fmt.Errorf("%w: MAIL_PORT must be between 0 and 65535", ErrInvalidConfig)
	}
	if config.Subject == "" {
		return fmt.Errorf("%w: MAIL_SUBJECT must not be empty", ErrInvalidConfig)
	}
	if strings.ContainsAny(config.Subject, "\r\n") {
		return fmt.Errorf("%w: MAIL_SUBJECT must not contain line breaks", ErrInvalidConfig)
	}
	if strings.ContainsAny(config.FromName, "\r\n") {
		return fmt.Errorf("%w: MAIL_FROM_NAME must not contain line breaks", ErrInvalidConfig)
	}
	if helo := strings.TrimSpace(config.HELO); helo != "" && !isValidFQDN(helo) {
		return fmt.Errorf("%w: MAIL_HELO_HOST must be a valid fully qualified domain name", ErrInvalidConfig)
	}
	if config.Timeout <= 0 {
		return fmt.Errorf("%w: MAIL_TIMEOUT must be positive", ErrInvalidConfig)
	}
	switch config.Security {
	case _securityStartTLS, _securitySSL, _securityNone:
		return nil
	default:
		return fmt.Errorf("%w: MAIL_SECURITY must be starttls, ssl, or none", ErrInvalidConfig)
	}
}

func parseSenderAddress(raw string) (*stdmail.Address, string, error) {
	trimmed := strings.TrimSpace(raw)
	if trimmed == "" || strings.ContainsAny(trimmed, "\r\n") {
		return nil, "", errors.New("sender address is empty or contains line breaks")
	}
	parsed, err := stdmail.ParseAddress(trimmed)
	if err != nil {
		return nil, "", err
	}
	_, domain, ok := strings.Cut(parsed.Address, "@")
	domain = strings.ToLower(strings.TrimSpace(domain))
	if !ok || !isValidFQDN(domain) {
		return nil, "", errors.New("sender domain must be a valid fully qualified domain name")
	}
	return parsed, domain, nil
}

// isValidFQDN checks that host is a syntactically valid multi-label domain
// name suitable for SMTP EHLO and RFC 5322 Message-ID right-hand sides,
// rejecting container IDs and local-only hostnames.
func isValidFQDN(host string) bool {
	host = strings.ToLower(strings.TrimSpace(host))
	if len(host) == 0 || len(host) > 253 {
		return false
	}
	if host == "localhost" || strings.HasSuffix(host, ".local") || strings.HasSuffix(host, ".localdomain") {
		return false
	}
	labels := strings.Split(host, ".")
	if len(labels) < 2 {
		return false
	}
	for _, label := range labels {
		if len(label) == 0 || len(label) > 63 {
			return false
		}
		if label[0] == '-' || label[len(label)-1] == '-' {
			return false
		}
		for i := range len(label) {
			ch := label[i]
			if !((ch >= 'a' && ch <= 'z') || (ch >= '0' && ch <= '9') || ch == '-') {
				return false
			}
		}
	}
	return true
}
