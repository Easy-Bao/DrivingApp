import { computed, type Ref } from 'vue'
import { fetchReport } from '@/features/reports/data/reports-api'
import type { ReportKind, ReportRange } from '@/features/reports/types'
import { useLiveResource } from '@/shared'

export const DEFAULT_REPORT_RANGE: ReportRange = 'last-30-days'
export const REPORTS_REFRESH_MS = 60_000

const REPORT_ERRORS: Record<ReportKind, string> = {
  trips: 'Unable to load the trips report.',
  revenue: 'Unable to load the revenue report.',
  drivers: 'Unable to load the driver report.',
  riders: 'Unable to load the rider report.',
  cancellations: 'Unable to load the cancellations report.',
  'peak-hours': 'Unable to load the peak hours report.',
  'document-expiry': 'Unable to load the document expiry report.',
}

export function useReport<Row>(kind: ReportKind, range: Ref<ReportRange>) {
  const resource = useLiveResource(() => fetchReport<Row>(kind, range.value), {
    intervalMs: REPORTS_REFRESH_MS,
    deps: [range],
    fallbackError: `${REPORT_ERRORS[kind]} Check your connection and try again.`,
  })
  const current = computed(() =>
    resource.data.value && (kind === 'document-expiry' || resource.data.value.range === range.value)
      ? resource.data.value
      : null,
  )
  return {
    rows: computed<Row[]>(() => current.value?.rows ?? []),
    timezone: computed(() => current.value?.timezone ?? ''),
    loaded: computed(() => current.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
  }
}
