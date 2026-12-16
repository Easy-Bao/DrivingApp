package domain

import "time"

type Operator struct {
	ID           int
	Name         string
	Email        string
	Phone        string
	Standing     AccountStanding
	JoinedAt     time.Time
	LastActiveAt *time.Time
	ActionCount  int64
}

type AuditView string

const (
	AuditViewAdmins AuditView = "admins"
	AuditViewAll    AuditView = "all"
)

func ParseAuditView(raw string) AuditView {
	if AuditView(raw) == AuditViewAll {
		return AuditViewAll
	}
	return AuditViewAdmins
}

type AuditEvent struct {
	ID         int
	ActorID    int
	ActorName  string
	ActorRole  string
	Action     string
	TargetType string
	TargetID   string
	Outcome    string
	CreatedAt  time.Time
}

type AuditRecord struct {
	ActorID    int
	Action     string
	TargetType string
	TargetID   string
	RequestID  string
}
