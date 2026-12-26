import { computed, type Ref } from 'vue'
import { fetchOverview } from '@/features/dashboard/data/overview-api'
import { toDashboardDataset } from '@/features/dashboard/domain/overview-dataset'
import type { DashboardDataset, DashboardKpi, DashboardTimeframe } from '@/features/dashboard/types'
import { formatCentavos, useLiveResource } from '@/shared'

export const OVERVIEW_REFRESH_MS = 30_000

const EMPTY_DATASET: DashboardDataset = {
  comparisonLabel: '',
  totalTrips: 0,
  completedTrips: 0,
  tripsDelta: '',
  activeRides: 0,
  onlineDrivers: 0,
  driversWithTrips: 0,
  revenueCentavos: 0,
  revenueDelta: '',
  completionRate: '—',
  completionDelta: '',
  series: [],
  bookingMix: [],
  statusMix: [],
}

export function useOverviewMetrics(timeframe: Ref<DashboardTimeframe>) {
  const overview = useLiveResource(() => fetchOverview(timeframe.value), {
    intervalMs: OVERVIEW_REFRESH_MS,
    deps: [timeframe],
    fallbackError: 'Unable to load the overview. Check your connection and try again.',
  })

  const activeDataset = computed<DashboardDataset>(() =>
    overview.data.value ? toDashboardDataset(overview.data.value) : EMPTY_DATASET,
  )
  const hasData = computed(() => overview.data.value !== null)
  const totalTrips = computed(() => activeDataset.value.totalTrips)
  const totalRevenueCentavos = computed(() => activeDataset.value.revenueCentavos)
  const totalRevenuePhp = computed(() => totalRevenueCentavos.value / 100)

  const kpis = computed<DashboardKpi[]>(() => {
    const data = activeDataset.value
    return [
      {
        key: 'rides',
        label: timeframe.value === 'today' ? 'Trips Today' : 'Total Trips',
        value: data.totalTrips.toLocaleString(),
        change: data.tripsDelta,
        comparisonLabel: data.comparisonLabel,
      },
      {
        key: 'drivers',
        label: 'Online Drivers',
        value: data.onlineDrivers.toLocaleString(),
        change: '',
        comparisonLabel: `${data.activeRides.toLocaleString()} trips in progress now`,
      },
      {
        key: 'revenue',
        label: 'Trip Fares',
        value: formatCentavos(data.revenueCentavos),
        change: data.revenueDelta,
        comparisonLabel: data.comparisonLabel,
      },
      {
        key: 'completion',
        label: 'Completion Rate',
        value: data.completionRate,
        change: data.completionDelta,
        comparisonLabel: data.comparisonLabel,
      },
    ]
  })

  return {
    activeDataset,
    hasData,
    totalTrips,
    totalRevenueCentavos,
    totalRevenuePhp,
    kpis,
    loading: overview.loading,
    error: overview.error,
    updatedAt: overview.updatedAt,
    refresh: overview.refresh,
  }
}
