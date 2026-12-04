package event

import (
	"context"
	"fmt"
)

type Sink interface {
	Publish(Envelope)
}

type GapAwareSink interface {
	Sink
	ResetAfterEventGap()
}

type MemoryPublisher struct {
	sinks []Sink
}

func NewMemoryPublisher(sinks ...Sink) *MemoryPublisher {
	filtered := make([]Sink, 0, len(sinks))
	for _, sink := range sinks {
		if sink != nil {
			filtered = append(filtered, sink)
		}
	}
	return &MemoryPublisher{sinks: filtered}
}

func (publisher *MemoryPublisher) Publish(_ context.Context, envelope Envelope) error {
	if err := envelope.Validate(); err != nil {
		return fmt.Errorf("publish realtime event: %w", err)
	}
	for _, sink := range publisher.sinks {
		sink.Publish(envelope)
	}
	return nil
}
