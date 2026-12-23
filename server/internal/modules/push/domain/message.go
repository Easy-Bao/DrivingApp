package domain

import (
	"errors"
	"time"
)

type Channel string

const (
	ChannelRides    Channel = "rides"
	ChannelMessages Channel = "messages"
	ChannelGeneral  Channel = "general"
)

var (
	ErrTokenUnregistered      = errors.New("push token is no longer registered")
	ErrTemporarilyUnavailable = errors.New("push service is temporarily unavailable")
)

type Message struct {
	Title   string
	Body    string
	Channel Channel
	Tag     string
	TTL     time.Duration
	Data    map[string]string
}
