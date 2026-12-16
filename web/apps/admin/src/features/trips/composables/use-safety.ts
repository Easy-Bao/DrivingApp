import { computed, type Ref } from 'vue'
import { TRIPS_REFRESH_MS } from '@/features/trips/composables/use-trips'
import { fetchTrips } from '@/features/trips/data/trips-api'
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
import { toTripRecord } from '@/features/trips/domain/trip-records'
import type {
  CancellationCase,
  ReportSeverity,
  ReportStatus,
  ReviewableResponsibility,
  SafetyReportRecord,
  SosIncident,
} from '@/features/trips/types'
import {
  actionFailure,
  attemptAction,
  pagedListState,
  refreshSharedLiveResources,
  usePagedList,
  useSharedLiveResource,
  type ActionResult,
  type BadgeTone,
} from '@/shared'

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

export type DisputeStatusFilter = 'ALL' | 'NEEDS_REVIEW' | 'DECIDED'

export interface CancellationDisputesOptions {
  search?: Ref<string>
  status?: Ref<DisputeStatusFilter>
}

export function useCancellationDisputes(options: CancellationDisputesOptions = {}) {
  const list = usePagedList(
    (request) =>
      fetchTrips(
        options.status?.value === 'NEEDS_REVIEW' ? 'pending_review' : 'cancelled',
        request,
      ),
    {
      sharedKey: 'trips:disputes',
      idOf: (trip) => trip.id,
      search: options.search,
      deps: options.status ? [options.status] : [],
      intervalMs: TRIPS_REFRESH_MS,
      fallbackError: 'Unable to load cancelled trips. Check your connection and try again.',
    },
  )
  const disputes = computed<CancellationCase[]>(() =>
    list.items.value
      .map(toTripRecord)
      .map(toCancellationCase)
      .filter((item): item is CancellationCase => item !== null),
  )

  async function resolveDispute(
    target: CancellationCase,
    input: ResolveDisputeInput,
  ): Promise<ActionResult> {
    const note = input.auditNote.trim()
    if (!note) return actionFailure('Add a note explaining the decision.')
    const attempt = await attemptAction(
      () => submitCancellationReview(target.rideId, input.responsibility, note),
      'Unable to save the decision. Try again.',
    )
    if (attempt.ok) {
      await Promise.all([
        list.refresh(),
        refreshSharedLiveResources(['trips:all', 'trips:cancelled']),
      ])
    }
    return attempt
  }

  return {
    disputes,
    ...pagedListState(list),
    responsibilityLabels: RESPONSIBILITY_LABELS,
    resolveDispute,
  }
}

export interface ModerateReportInput {
  status: Exclude<ReportStatus, 'submitted'>
  moderationNote: string
}

export function useSafetyReports() {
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
  ): Promise<ActionResult> {
    const note = input.moderationNote.trim()
    if (!note) return actionFailure('Add a note explaining the decision.')
    const attempt = await attemptAction(
      () => submitSafetyReview(target.reportId, input.status, note),
      'Unable to save the review. Try again.',
    )
    if (attempt.ok) await resource.refresh()
    return attempt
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

  async function resolveAlert(target: SosIncident, summary: string): Promise<ActionResult> {
    const note = summary.trim()
    if (!note) return actionFailure('Confirm everyone is safe and add a short note.')
    const attempt = await attemptAction(
      () => resolveEmergencyStop(target.eventId, note),
      'Unable to resolve this alert. Try again.',
    )
    if (attempt.ok) await resource.refresh()
    return attempt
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
