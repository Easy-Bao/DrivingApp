import { computed } from 'vue'
import { useAuditLogs } from '@/features/settings'
import { useTripList } from '@/features/trips/composables/use-trips'
import {
  fetchEmergencyStops,
  fetchSafetyReports,
  resolveEmergencyStop,
  submitCancellationReview,
  submitSafetyReview,
} from '@/features/trips/data/safety-api'
import {
  RESPONSIBILITY_LABELS,
  toCancellationCase,
  toSafetyReport,
  toSosIncident,
} from '@/features/trips/domain/safety-records'
import type {
  CancellationCase,
  ReportSeverity,
  ReportStatus,
  ReviewableResponsibility,
  SafetyReportRecord,
  SosIncident,
  TripActionResult,
} from '@/features/trips/types'
import { describeLoadError, useSharedLiveResource, type BadgeTone } from '@/shared'

export const SAFETY_REFRESH_MS = 15_000

export function safetySeverityTone(severity: ReportSeverity): BadgeTone {
  if (severity === 'critical') return 'danger'
  if (severity === 'high') return 'warning'
  return 'neutral'
}

export function safetyStatusTone(status: ReportStatus): BadgeTone {
  if (status === 'submitted') return 'warning'
  if (status === 'under_review') return 'info'
  if (status === 'resolved') return 'success'
  return 'neutral'
}

export function formatSafetyStatusLabel(status: ReportStatus): string {
  switch (status) {
    case 'submitted':
      return 'New'
    case 'under_review':
      return 'Under Review'
    case 'resolved':
      return 'Resolved'
    default:
      return 'Dismissed'
  }
}

export interface ResolveDisputeInput {
  responsibility: ReviewableResponsibility
  auditNote: string
}

export function useCancellationDisputes() {
  const { appendAuditLog } = useAuditLogs()
  const list = useTripList('cancelled')
  const disputes = computed<CancellationCase[]>(() =>
    list.trips.value
      .map(toCancellationCase)
      .filter((item): item is CancellationCase => item !== null),
  )

  async function resolveDispute(
    target: CancellationCase,
    input: ResolveDisputeInput,
  ): Promise<TripActionResult> {
    const note = input.auditNote.trim()
    if (!note) return { ok: false, error: 'Add a note explaining the decision.' }
    try {
      await submitCancellationReview(target.rideId, input.responsibility, note)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to save the decision. Try again.'),
      }
    }
    appendAuditLog({
      action: 'DISPUTE_RESOLVED',
      targetEntity: `${target.id} (${target.tripId})`,
      severity: 'Info',
      payload: { responsibility: input.responsibility, reason: note },
    })
    await list.refresh()
    return { ok: true }
  }

  return {
    disputes,
    hasMore: list.hasMore,
    loaded: list.loaded,
    loading: list.loading,
    error: list.error,
    refresh: list.refresh,
    responsibilityLabels: RESPONSIBILITY_LABELS,
    resolveDispute,
  }
}

export interface ModerateReportInput {
  status: Exclude<ReportStatus, 'submitted'>
  moderationNote: string
}

export function useSafetyReports() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('safety-reports', fetchSafetyReports, {
    intervalMs: SAFETY_REFRESH_MS,
    fallbackError: 'Unable to load safety reports. Check your connection and try again.',
  })
  const reports = computed<SafetyReportRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toSafetyReport),
  )
  const openReportCount = computed(
    () =>
      reports.value.filter((item) => item.status === 'submitted' || item.status === 'under_review')
        .length,
  )
  const criticalOpenCount = computed(
    () =>
      reports.value.filter(
        (item) =>
          item.severity === 'critical' &&
          (item.status === 'submitted' || item.status === 'under_review'),
      ).length,
  )

  async function moderateReport(
    target: SafetyReportRecord,
    input: ModerateReportInput,
  ): Promise<TripActionResult> {
    const note = input.moderationNote.trim()
    if (!note) return { ok: false, error: 'Add a note explaining the decision.' }
    try {
      await submitSafetyReview(target.reportId, input.status, note)
    } catch (error) {
      return { ok: false, error: describeLoadError(error, 'Unable to save the review. Try again.') }
    }
    appendAuditLog({
      action: 'SAFETY_REPORT_MODERATED',
      targetEntity: `${target.id} (${target.tripId})`,
      severity: target.severity === 'critical' ? 'Critical' : 'Warning',
      payload: { status: input.status, moderationNote: note },
    })
    await resource.refresh()
    return { ok: true }
  }

  return {
    reports,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    openReportCount,
    criticalOpenCount,
    safetySeverityTone,
    safetyStatusTone,
    formatSafetyStatusLabel,
    moderateReport,
  }
}

export function useSosAlerts() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('emergencies', fetchEmergencyStops, {
    intervalMs: SAFETY_REFRESH_MS,
    fallbackError: 'Unable to load SOS alerts. Check your connection and try again.',
  })
  const alerts = computed<SosIncident[]>(() =>
    (resource.data.value?.items ?? []).map(toSosIncident),
  )
  const activeAlertsCount = computed(
    () => alerts.value.filter((alert) => alert.status === 'Active').length,
  )
  const resolvedAlertsCount = computed(
    () => alerts.value.filter((alert) => alert.status === 'Resolved').length,
  )

  async function resolveAlert(target: SosIncident, summary: string): Promise<TripActionResult> {
    const note = summary.trim()
    if (!note) return { ok: false, error: 'Confirm everyone is safe and add a short note.' }
    try {
      await resolveEmergencyStop(target.eventId, note)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to resolve this alert. Try again.'),
      }
    }
    appendAuditLog({
      action: 'SOS_ALERT_RESOLVED',
      targetEntity: `${target.id} (${target.tripId})`,
      severity: 'Warning',
      payload: { summary: note },
    })
    await resource.refresh()
    return { ok: true }
  }

  return {
    alerts,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    activeAlertsCount,
    resolvedAlertsCount,
    resolveAlert,
  }
}
