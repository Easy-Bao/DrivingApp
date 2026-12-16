import { computed, ref, watch, type Ref } from 'vue'
import { fetchTrip, fetchTrips, type TripView } from '@/features/trips/data/trips-api'
import { toTimelineEntry, toTripRecord } from '@/features/trips/domain/trip-records'
import type { TripRecord, TripStatus, TripTimelineEntry } from '@/features/trips/types'
import { describeError, pagedListState, usePagedList, type BadgeTone } from '@/shared'

export const TRIPS_REFRESH_MS = 15_000

export function tripStatusTone(status: TripStatus): BadgeTone {
  if (status === 'Completed') return 'success'
  if (status === 'In Progress') return 'info'
  if (status === 'Dispatching') return 'warning'
  return 'danger'
}

export interface TripListOptions {
  search?: Ref<string>
}

export function useTripList(view: TripView, options: TripListOptions = {}) {
  const list = usePagedList((request) => fetchTrips(view, request), {
    sharedKey: `trips:${view}`,
    idOf: (trip) => trip.id,
    search: options.search,
    intervalMs: TRIPS_REFRESH_MS,
    fallbackError: 'Unable to load trips. Check your connection and try again.',
  })
  const trips = computed<TripRecord[]>(() => list.items.value.map(toTripRecord))
  return {
    trips,
    ...pagedListState(list),
    updatedAt: list.firstPage.updatedAt,
  }
}

export function useTrips(options: TripListOptions = {}) {
  const list = useTripList('all', options)
  const { trips } = list

  const completedCount = computed(
    () => trips.value.filter((trip) => trip.status === 'Completed').length,
  )
  const activeCount = computed(
    () =>
      trips.value.filter((trip) => trip.status === 'In Progress' || trip.status === 'Dispatching')
        .length,
  )
  const averageFareCentavos = computed(() => {
    const completed = trips.value.filter((trip) => trip.status === 'Completed')
    if (completed.length === 0) return 0
    const total = completed.reduce((sum, trip) => sum + trip.fareCentavos, 0)
    return Math.round(total / completed.length)
  })
  const completionRateLabel = computed(() => {
    const resolved = trips.value.filter(
      (trip) => trip.status === 'Completed' || trip.status === 'Cancelled',
    ).length
    if (resolved === 0) return '—'
    return `${((completedCount.value / resolved) * 100).toFixed(1)}%`
  })

  return {
    ...list,
    completedCount,
    activeCount,
    averageFareCentavos,
    completionRateLabel,
    tripStatusTone,
  }
}

export function useTripTimeline(rideId: Ref<number | null>) {
  const timeline = ref<TripTimelineEntry[]>([])
  const loading = ref(false)
  const error = ref('')
  let requestId = 0

  async function load(id: number) {
    const current = ++requestId
    loading.value = true
    error.value = ''
    try {
      const detail = await fetchTrip(id)
      if (current !== requestId) return
      timeline.value = detail.events.map(toTimelineEntry)
    } catch (loadError) {
      if (current !== requestId) return
      timeline.value = []
      error.value = describeError(loadError, 'Unable to load the trip timeline.')
    } finally {
      if (current === requestId) loading.value = false
    }
  }

  watch(
    rideId,
    (id) => {
      if (id === null) {
        requestId += 1
        timeline.value = []
        loading.value = false
        error.value = ''
        return
      }
      void load(id)
    },
    { immediate: true },
  )

  return { timeline, loading, error, reload: () => rideId.value !== null && load(rideId.value) }
}
