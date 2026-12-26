import type { OverviewPayload, OverviewTotalsPayload } from '@/features/dashboard/data/overview-api'
import type {
  BookingSlice,
  DashboardDataset,
  DashboardTimeframe,
  StatusMetric,
} from '@/features/dashboard/types'

const COMPARISON_LABELS: Record<DashboardTimeframe, string> = {
  today: 'vs same time yesterday',
  '7d': 'vs prior 7 days',
  '30d': 'vs prior 30 days',
}

function safeCount(value: unknown): number {
  return typeof value === 'number' && Number.isFinite(value) && value > 0 ? value : 0
}

function share(count: number, total: number): number {
  return total > 0 ? (count / total) * 100 : 0
}

function formatShare(count: number, total: number): string {
  return `${share(count, total).toFixed(1)}%`
}

export function formatChange(current: number, previous: number): string {
  if (previous <= 0) return current > 0 ? 'New' : '0%'
  const change = Math.round(((current - previous) / previous) * 100)
  return `${change > 0 ? '+' : ''}${change}%`
}

export function completionRate(totals: OverviewTotalsPayload): number | null {
  const finished = safeCount(totals.completed) + safeCount(totals.cancelled)
  return finished > 0 ? (safeCount(totals.completed) / finished) * 100 : null
}

function formatPointChange(current: number | null, previous: number | null): string {
  if (current === null || previous === null) return ''
  const change = current - previous
  return `${change > 0 ? '+' : ''}${change.toFixed(1)} pts`
}

export function toDashboardDataset(payload: OverviewPayload): DashboardDataset {
  const current = payload.current
  const trips = safeCount(current.trips)
  const targeted = Math.min(trips, safeCount(current.targeted_bookings))
  const broadcast = trips - targeted
  const targetedPercent = trips > 0 ? Math.round(share(targeted, trips)) : 0

  const bookingMix: BookingSlice[] = [
    {
      key: 'broadcast',
      label: 'Open Broadcast',
      count: broadcast,
      percent: trips > 0 ? 100 - targetedPercent : 0,
    },
    { key: 'targeted', label: 'Chosen Driver', count: targeted, percent: targetedPercent },
  ]

  const statusCounts = [
    { key: 'completed', label: 'Completed', count: safeCount(current.completed) },
    { key: 'in_progress', label: 'In Progress', count: safeCount(current.in_progress) },
    { key: 'dispatching', label: 'Dispatching', count: safeCount(current.dispatching) },
    { key: 'cancelled', label: 'Cancelled', count: safeCount(current.cancelled) },
  ] as const
  const statusMix: StatusMetric[] = statusCounts.map((status) => ({
    ...status,
    share: formatShare(status.count, trips),
  }))

  const currentRate = completionRate(current)
  const previousRate = completionRate(payload.previous)

  return {
    comparisonLabel: COMPARISON_LABELS[payload.range] ?? 'vs prior period',
    totalTrips: trips,
    completedTrips: safeCount(current.completed),
    tripsDelta: formatChange(trips, safeCount(payload.previous.trips)),
    activeRides: safeCount(payload.live.active_rides),
    onlineDrivers: safeCount(payload.live.online_drivers),
    driversWithTrips: safeCount(current.active_drivers),
    revenueCentavos: safeCount(current.revenue_amount),
    revenueDelta: formatChange(
      safeCount(current.revenue_amount),
      safeCount(payload.previous.revenue_amount),
    ),
    completionRate: currentRate === null ? '—' : `${currentRate.toFixed(1)}%`,
    completionDelta: formatPointChange(currentRate, previousRate),
    series: payload.buckets.map((bucket) => ({
      label: bucket.label,
      trips: safeCount(bucket.trips),
      revenuePhp: safeCount(bucket.revenue_amount) / 100,
    })),
    bookingMix,
    statusMix,
  }
}
