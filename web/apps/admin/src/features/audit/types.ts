export type AuditActorRole = 'admin' | 'driver' | 'passenger' | 'other'

export type AuditTone = 'warning' | 'neutral'

export interface AuditEntry {
  id: string
  eventId: number
  actorName: string
  actorRole: AuditActorRole
  actorRoleLabel: string
  action: string
  actionLabel: string
  target: string
  outcome: string
  tone: AuditTone
  createdAt: string
}
