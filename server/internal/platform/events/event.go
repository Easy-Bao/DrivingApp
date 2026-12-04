package event

type RealtimeEvent struct {
	Type    Type
	Scope   Scope
	Payload map[string]any
}
