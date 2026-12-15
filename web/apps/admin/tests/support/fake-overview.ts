import type { OverviewPayload } from '@/features/dashboard'

export function overviewPayload(range: OverviewPayload['range']): OverviewPayload {
  if (range === '7d') {
    return {
      range,
      generated_at: '2026-12-15T02:30:00Z',
      current: {
        trips: 40,
        completed: 30,
        cancelled: 6,
        dispatching: 1,
        in_progress: 3,
        revenue_amount: 900000,
        active_drivers: 7,
        targeted_bookings: 10,
      },
      previous: {
        trips: 32,
        completed: 24,
        cancelled: 8,
        dispatching: 0,
        in_progress: 0,
        revenue_amount: 1000000,
        active_drivers: 5,
        targeted_bookings: 8,
      },
      buckets: ['Wed', 'Thu', 'Fri', 'Sat', 'Sun', 'Mon', 'Tue'].map((label, index) => ({
        label,
        started_at: `2026-12-${String(9 + index).padStart(2, '0')}T00:00:00+08:00`,
        trips: index === 2 ? 12 : 4,
        revenue_amount: index === 4 ? 300000 : 100000,
      })),
      live: { active_rides: 3, online_drivers: 5 },
    }
  }
  return {
    range,
    generated_at: '2026-12-15T02:30:00Z',
    current: {
      trips: 0,
      completed: 0,
      cancelled: 0,
      dispatching: 0,
      in_progress: 0,
      revenue_amount: 0,
      active_drivers: 0,
      targeted_bookings: 0,
    },
    previous: {
      trips: 0,
      completed: 0,
      cancelled: 0,
      dispatching: 0,
      in_progress: 0,
      revenue_amount: 0,
      active_drivers: 0,
      targeted_bookings: 0,
    },
    buckets: ['00–03', '03–06'].map((label) => ({
      label,
      started_at: '2026-12-15T00:00:00+08:00',
      trips: 0,
      revenue_amount: 0,
    })),
    live: { active_rides: 0, online_drivers: 2 },
  }
}
