import { computed } from 'vue'
import { fetchBidSessions, type BidSessionView } from '@/features/trips/data/trips-api'
import { toBidSession } from '@/features/trips/domain/trip-records'
import { TRIPS_REFRESH_MS, useTripList } from '@/features/trips/composables/use-trips'
import type { BidSession, BidSessionStatus } from '@/features/trips/types'
import { useDrivers } from '@/features/users'
import { useSharedLiveResource, type BadgeTone } from '@/shared'

export function bidSessionStatusTone(status: BidSessionStatus): BadgeTone {
  switch (status) {
    case 'open':
      return 'warning'
    case 'accepted':
      return 'success'
    case 'declined':
    case 'cancelled':
      return 'danger'
    default:
      return 'neutral'
  }
}

function useBidSessionList(view: BidSessionView) {
  const resource = useSharedLiveResource(`bid-sessions:${view}`, () => fetchBidSessions(view), {
    intervalMs: TRIPS_REFRESH_MS,
    fallbackError: 'Unable to load bidding sessions. Check your connection and try again.',
  })
  const sessions = computed<BidSession[]>(() => {
    const now = resource.updatedAt.value?.getTime() ?? Date.now()
    return (resource.data.value?.items ?? []).map((item) => toBidSession(item, now))
  })
  return {
    sessions,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    updatedAt: resource.updatedAt,
    refresh: resource.refresh,
  }
}

export function useBiddingSessions() {
  const list = useBidSessionList('all')
  const { sessions } = list

  const openSessionCount = computed(
    () => sessions.value.filter((session) => session.status === 'open').length,
  )
  const acceptanceRateLabel = computed(() => {
    const finished = sessions.value.filter((session) => session.status !== 'open')
    if (finished.length === 0) return '—'
    const accepted = finished.filter((session) => session.status === 'accepted').length
    return `${Math.round((accepted / finished.length) * 100)}%`
  })

  return { ...list, openSessionCount, acceptanceRateLabel, bidSessionStatusTone }
}

export function useLiveDispatch() {
  const rides = useTripList('active')
  const requests = useBidSessionList('open')
  const drivers = useDrivers()

  const waitingRequests = computed(() =>
    requests.sessions.value.filter((session) => session.status === 'open'),
  )
  const onlineDrivers = computed(() =>
    drivers.drivers.value.filter((driver) => driver.online && driver.status === 'Active'),
  )
  const busyDriverIds = computed(
    () =>
      new Set(
        rides.trips.value.map((trip) => trip.driverId).filter((id): id is number => id !== null),
      ),
  )

  async function refresh() {
    await Promise.all([rides.refresh(), requests.refresh(), drivers.refresh()])
  }

  return {
    activeRides: rides.trips,
    waitingRequests,
    onlineDrivers,
    busyDriverIds,
    loaded: computed(() => rides.loaded.value && requests.loaded.value && drivers.loaded.value),
    loading: computed(() => rides.loading.value || requests.loading.value || drivers.loading.value),
    error: computed(() => rides.error.value || requests.error.value || drivers.error.value),
    updatedAt: rides.updatedAt,
    refresh,
  }
}
