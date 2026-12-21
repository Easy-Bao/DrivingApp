import type { AuditEventPayload } from '@/features/audit/data/audit-api'
import type { AuditActorRole, AuditEntry, AuditTone } from '@/features/audit/types'

const ACTION_LABELS: Record<string, string> = {
  'document.viewed': 'Opened a document',
  'document.reviewed': 'Reviewed a document',
  'document.reopened': 'Reopened a rejected document',
  'document.expiry_reminded': 'Sent a document expiry reminder',
  'document.expiry_reminders_sent': 'Sent due document expiry reminders',
  'credit_payment_details.updated': 'Updated top-up payment details',
  'credit_top_up.approved': 'Approved a credit top-up',
  'credit_top_up.rejected': 'Rejected a credit top-up',
  'trip.cancellation_reviewed': 'Reviewed a cancellation',
  'safety_report.reviewed': 'Reviewed a safety report',
  'emergency.resolved': 'Resolved an SOS alert',
  'settlement.resolved': 'Resolved a settlement',
  'review.comment_hidden': 'Hid a review comment',
  'review.comment_restored': 'Restored a review comment',
  'pricing.updated': 'Changed prices',
  'driver.suspended': 'Suspended a driver',
  'driver.reactivated': 'Reactivated a driver',
  'rider.suspended': 'Suspended a rider',
  'rider.reactivated': 'Reactivated a rider',
  'operator.created': 'Added an admin account',
  'operator.suspended': 'Suspended an operator',
  'operator.reactivated': 'Reactivated an operator',
  'announcement.sent': 'Sent an announcement',
  'account.renamed': 'Changed their name',
  'ride.started': 'Started a trip',
  'ride.completed': 'Completed a trip',
  'ride.cancelled': 'Cancelled a trip',
  'ride.emergency_stopped': 'Stopped a trip with SOS',
  'ride.passenger_no_show': 'Marked the rider as a no-show',
  'ride.cash_settled': 'Confirmed cash payment',
  'ride.status_changed': 'Updated a trip',
}

const WARNING_ACTIONS = new Set([
  'pricing.updated',
  'credit_payment_details.updated',
  'driver.suspended',
  'rider.suspended',
  'operator.suspended',
  'review.comment_hidden',
  'ride.emergency_stopped',
])

const TARGET_LABELS: Record<string, string> = {
  ride: 'Trip',
  settlement: 'Settlement',
  safety_report: 'Safety report',
  emergency: 'SOS alert',
  review: 'Review',
  document: 'Document',
  credit_top_up: 'Credit top-up',
  credit_payment_details: 'Top-up payment details',
  user: 'Account',
  pricing: 'Pricing',
  announcement: 'Announcement',
}

const ROLE_LABELS: Record<AuditActorRole, string> = {
  admin: 'Admin',
  driver: 'Driver',
  passenger: 'Rider',
  other: 'User',
}

function actorRole(raw: string): AuditActorRole {
  return raw === 'admin' || raw === 'driver' || raw === 'passenger' ? raw : 'other'
}

function humanize(action: string): string {
  const text = action.replace(/[._]+/g, ' ').trim()
  return text ? text.charAt(0).toUpperCase() + text.slice(1) : 'Unknown action'
}

export function auditActionLabel(action: string): string {
  return ACTION_LABELS[action] ?? humanize(action)
}

export function auditTargetLabel(targetType: string, targetId: string): string {
  const label = TARGET_LABELS[targetType] ?? humanize(targetType)
  if (!targetId) return label
  if (targetType === 'settlement') return `${label} STL-${targetId}`
  return `${label} #${targetId}`
}

export function auditTone(action: string): AuditTone {
  return WARNING_ACTIONS.has(action) ? 'warning' : 'neutral'
}

export function toAuditEntry(payload: AuditEventPayload): AuditEntry {
  const role = actorRole(payload.actor_role)
  return {
    id: `AUD-${payload.id}`,
    eventId: payload.id,
    actorName: payload.actor_name || `User ${payload.actor_id}`,
    actorRole: role,
    actorRoleLabel: ROLE_LABELS[role],
    action: payload.action,
    actionLabel: auditActionLabel(payload.action),
    target: auditTargetLabel(payload.target_type, payload.target_id),
    outcome: payload.outcome,
    tone: auditTone(payload.action),
    createdAt: payload.created_at,
  }
}
