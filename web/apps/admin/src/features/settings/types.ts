export type AuditSeverity = 'Critical' | 'Warning' | 'Info'

export interface AuditLogEntry {
  id: string
  actor: string
  role: string
  action: string
  targetEntity: string
  ipAddress: string
  severity: AuditSeverity
  timestamp: string
  payloadDiff: string
}

export interface AppendAuditLogInput {
  action: string
  targetEntity: string
  severity: AuditSeverity
  payload: Record<string, unknown>
}
