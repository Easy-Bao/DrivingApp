import { ref } from 'vue'
import { ROLE_PROFILES, getAuthSession } from '@/core'
import { INITIAL_AUDIT_LOGS } from '@/features/settings/data/settings.seed'
import type { AppendAuditLogInput, AuditLogEntry } from '@/features/settings/types'

const auditLogs = ref<AuditLogEntry[]>(structuredClone([...INITIAL_AUDIT_LOGS]))

let auditSequence = 8905

function resolveActiveOperator(): { actor: string; role: string } {
  const session = getAuthSession()
  const roleLabel = session.role ? ROLE_PROFILES[session.role].label : ROLE_PROFILES.admin.label
  return {
    actor: session.operatorName || session.operatorEmail,
    role: roleLabel,
  }
}

function appendAuditEntry(input: AppendAuditLogInput): AuditLogEntry {
  const { actor, role } = resolveActiveOperator()
  const entry: AuditLogEntry = {
    id: `AUD-7016-${auditSequence++}`,
    actor,
    role,
    action: input.action,
    targetEntity: input.targetEntity,
    ipAddress: '103.164.28.41',
    severity: input.severity,
    timestamp: 'Just Now · PHT',
    payloadDiff: JSON.stringify(input.payload),
  }
  auditLogs.value.unshift(entry)
  return entry
}

export function resetSettingsForTesting(): void {
  auditLogs.value = structuredClone([...INITIAL_AUDIT_LOGS])
  auditSequence = 8905
}

export function useAuditLogs() {
  return {
    logs: auditLogs,
    appendAuditLog: appendAuditEntry,
  }
}
