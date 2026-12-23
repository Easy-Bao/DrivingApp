package fcm

import (
	"bytes"
	"context"
	"encoding/json"
	"errors"
	"fmt"
	"io"
	"net/http"
	"net/url"
	"strconv"
	"strings"
	"time"

	"github.com/Easy-Bao/DrivingApp/server/internal/modules/push/domain"
	"golang.org/x/oauth2"
	"golang.org/x/oauth2/google"
)

const (
	_messagingScope   = "https://www.googleapis.com/auth/firebase.messaging"
	_defaultEndpoint  = "https://fcm.googleapis.com"
	_requestTimeout   = 10 * time.Second
	_maxResponseBytes = 64 << 10
)

type Sender struct {
	client    *http.Client
	projectID string
	endpoint  string
}

type Option func(*Sender)

func WithEndpoint(endpoint string) Option {
	return func(sender *Sender) {
		if endpoint = strings.TrimRight(strings.TrimSpace(endpoint), "/"); endpoint != "" {
			sender.endpoint = endpoint
		}
	}
}

func NewSender(client *http.Client, projectID string, options ...Option) (*Sender, error) {
	projectID = strings.TrimSpace(projectID)
	if client == nil || projectID == "" {
		return nil, errors.New("firebase messaging client and project id are required")
	}
	sender := &Sender{client: client, projectID: projectID, endpoint: _defaultEndpoint}
	for _, option := range options {
		if option != nil {
			option(sender)
		}
	}
	return sender, nil
}

func NewSenderFromServiceAccount(ctx context.Context, serviceAccountJSON []byte) (*Sender, error) {
	credentials, err := google.CredentialsFromJSONWithType(
		ctx,
		serviceAccountJSON,
		google.ServiceAccount,
		_messagingScope,
	)
	if err != nil {
		return nil, fmt.Errorf("parse firebase service account: %w", err)
	}
	if credentials.ProjectID == "" {
		return nil, errors.New("firebase service account has no project id")
	}
	client := oauth2.NewClient(context.WithoutCancel(ctx), credentials.TokenSource)
	client.Timeout = _requestTimeout
	return NewSender(client, credentials.ProjectID)
}

type androidNotification struct {
	ChannelID string `json:"channel_id,omitempty"`
	Tag       string `json:"tag,omitempty"`
}

type androidConfig struct {
	Priority     string              `json:"priority"`
	TTL          string              `json:"ttl,omitempty"`
	CollapseKey  string              `json:"collapse_key,omitempty"`
	Notification androidNotification `json:"notification"`
}

type notification struct {
	Title string `json:"title"`
	Body  string `json:"body"`
}

type message struct {
	Token        string            `json:"token"`
	Notification notification      `json:"notification"`
	Data         map[string]string `json:"data,omitempty"`
	Android      androidConfig     `json:"android"`
}

type sendRequest struct {
	Message message `json:"message"`
}

type errorResponse struct {
	Error struct {
		Status  string `json:"status"`
		Message string `json:"message"`
		Details []struct {
			ErrorCode string `json:"errorCode"`
		} `json:"details"`
	} `json:"error"`
}

func (sender *Sender) Send(ctx context.Context, token string, push domain.Message) error {
	if sender == nil || sender.client == nil {
		return errors.New("firebase messaging sender is not configured")
	}
	payload := sendRequest{Message: message{
		Token:        token,
		Notification: notification{Title: push.Title, Body: push.Body},
		Data:         push.Data,
		Android: androidConfig{
			Priority:    "HIGH",
			CollapseKey: push.Tag,
			Notification: androidNotification{
				ChannelID: string(push.Channel),
				Tag:       push.Tag,
			},
		},
	}}
	if push.TTL > 0 {
		payload.Message.Android.TTL = strconv.FormatInt(int64(push.TTL/time.Second), 10) + "s"
	}
	body, err := json.Marshal(payload)
	if err != nil {
		return fmt.Errorf("encode firebase message: %w", err)
	}
	endpoint := sender.endpoint + "/v1/projects/" + url.PathEscape(sender.projectID) + "/messages:send"
	request, err := http.NewRequestWithContext(ctx, http.MethodPost, endpoint, bytes.NewReader(body))
	if err != nil {
		return fmt.Errorf("build firebase request: %w", err)
	}
	request.Header.Set("Content-Type", "application/json")
	response, err := sender.client.Do(request)
	if err != nil {
		return fmt.Errorf("send firebase message: %w: %w", domain.ErrTemporarilyUnavailable, err)
	}
	defer response.Body.Close()
	responseBody, _ := io.ReadAll(io.LimitReader(response.Body, _maxResponseBytes))
	if response.StatusCode >= 200 && response.StatusCode < 300 {
		return nil
	}
	return classifyError(response.StatusCode, responseBody)
}

func classifyError(statusCode int, body []byte) error {
	var decoded errorResponse
	_ = json.Unmarshal(body, &decoded)
	code := decoded.Error.Status
	for _, detail := range decoded.Error.Details {
		if detail.ErrorCode != "" {
			code = detail.ErrorCode
		}
	}
	switch code {
	case "UNREGISTERED", "SENDER_ID_MISMATCH":
		return domain.ErrTokenUnregistered
	}
	if statusCode == http.StatusNotFound {
		return domain.ErrTokenUnregistered
	}
	if code == "" {
		code = http.StatusText(statusCode)
	}
	if statusCode == http.StatusTooManyRequests || statusCode >= http.StatusInternalServerError {
		return fmt.Errorf("firebase messaging: %w: %d %s", domain.ErrTemporarilyUnavailable, statusCode, code)
	}
	return fmt.Errorf("firebase messaging rejected the message: %d %s", statusCode, code)
}
