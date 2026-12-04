package event

import (
	"context"
	"encoding/json"
	"errors"
	"fmt"

	redisclient "github.com/redis/go-redis/v9"
)

const _redisEventChannel = "driveapp:realtime:events:v1"

func topicChannel(base, topic string) string {
	return base + ":topic:" + topic
}

type serializedEventFrame struct {
	Origin   string          `json:"origin"`
	Envelope json.RawMessage `json:"envelope"`
}

type DistributedPublisher struct {
	client  *redisclient.Client
	origin  string
	channel string
	sinks   []Sink
}

func NewDistributedTransport(
	client *redisclient.Client,
	sinks ...Sink,
) (*DistributedPublisher, *DistributedSubscriber) {
	channel := _redisEventChannel
	if client != nil {
		channel = fmt.Sprintf("%s:%d", channel, client.Options().DB)
	}
	return newDistributedTransport(client, channel, sinks...)
}

func newDistributedTransport(
	client *redisclient.Client,
	channel string,
	sinks ...Sink,
) (*DistributedPublisher, *DistributedSubscriber) {
	origin := NewID()
	filteredSinks := make([]Sink, 0, len(sinks))
	for _, sink := range sinks {
		if sink != nil {
			filteredSinks = append(filteredSinks, sink)
		}
	}

	return &DistributedPublisher{
		client:  client,
		origin:  origin,
		channel: channel,
		sinks:   filteredSinks,
	}, &DistributedSubscriber{
		client:  client,
		origin:  origin,
		channel: channel,
		sinks:   filteredSinks,
		ready:   make(chan struct{}),

		interest:        make(map[string]struct{}),
		interestChanged: make(chan struct{}, 1),
	}
}

func (publisher *DistributedPublisher) Publish(ctx context.Context, envelope Envelope) error {
	if publisher == nil || publisher.client == nil {
		return errors.New("publish realtime event: redis client is required")
	}
	if ctx == nil {
		return errors.New("publish realtime event: context is required")
	}

	encodedEnvelope, err := envelope.Encode()
	if err != nil {
		return fmt.Errorf("publish realtime event: %w", err)
	}
	encodedFrame, err := json.Marshal(serializedEventFrame{
		Origin:   publisher.origin,
		Envelope: encodedEnvelope,
	})
	if err != nil {
		return fmt.Errorf("encode redis realtime event: %w", err)
	}

	for _, sink := range publisher.sinks {
		sink.Publish(envelope)
	}
	if !envelope.Type.Droppable() {
		if err := publisher.client.Publish(ctx, publisher.channel, encodedFrame).Err(); err != nil {
			return fmt.Errorf("publish realtime event to redis: %w", err)
		}
		return nil
	}
	pipeline := publisher.client.Pipeline()
	for _, topic := range envelope.Topics() {
		pipeline.Publish(ctx, topicChannel(publisher.channel, topic), encodedFrame)
	}
	if _, err := pipeline.Exec(ctx); err != nil {
		return fmt.Errorf("publish realtime update to redis: %w", err)
	}
	return nil
}
