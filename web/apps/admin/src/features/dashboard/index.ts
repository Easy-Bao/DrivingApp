export type {
  BookingSlice,
  BookingSliceKey,
  ChartMetric,
  DashboardDataset,
  DashboardKpi,
  DashboardKpiKey,
  DashboardTimeframe,
  StatusMetric,
  StatusOutcomeKey,
  VolumeBucket,
} from '@/features/dashboard/types'

export {
  buildBarSlots,
  buildDonutSegments,
  buildFlatBaselinePath,
  buildGridTicks,
  buildTrendPath,
  computeNiceMaxValue,
  findPeakBucketIndex,
  type BarSlot,
  type DonutSegment,
  type GridTick,
  type PlotBounds,
} from '@/features/dashboard/domain/chart-geometry'

export {
  OVERVIEW_REFRESH_MS,
  useOverviewMetrics,
} from '@/features/dashboard/composables/use-overview-metrics'
export {
  completionRate,
  formatChange,
  toDashboardDataset,
} from '@/features/dashboard/domain/overview-dataset'
export {
  fetchOverview,
  type OverviewBucketPayload,
  type OverviewPayload,
  type OverviewTotalsPayload,
} from '@/features/dashboard/data/overview-api'

export { default as FleetDistributionCard } from '@/features/dashboard/components/FleetDistributionCard.vue'
export { default as TripVolumeChart } from '@/features/dashboard/components/TripVolumeChart.vue'
