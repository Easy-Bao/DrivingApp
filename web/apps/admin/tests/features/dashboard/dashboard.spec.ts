import { effectScope, ref } from 'vue'
import { describe, expect, it, vi } from 'vitest'
import { flushPromises } from '@vue/test-utils'
import {
  buildBarSlots,
  buildDonutSegments,
  buildGridTicks,
  buildTrendPath,
  computeNiceMaxValue,
  findPeakBucketIndex,
  formatChange,
  toDashboardDataset,
  useOverviewMetrics,
  type DashboardTimeframe,
} from '@/features/dashboard'
import { overviewPayload } from '../../support/fake-overview'

describe('dashboard geometry & useOverviewMetrics', () => {
  it('computes O(n) contiguous donut segments summing to full circumference', () => {
    const circumference = 2 * Math.PI * 36
    const segments = buildDonutSegments(
      [
        { key: 'broadcast', label: 'Open Broadcast', count: 60, percent: 60 },
        { key: 'targeted', label: 'Chosen Driver', count: 40, percent: 40 },
      ],
      circumference,
    )

    expect(segments).toHaveLength(2)
    expect(segments[0]!.dashOffset).toBe(0)
    const seg0Len = (60 / 100) * circumference
    expect(segments[1]!.dashOffset).toBeCloseTo(-seg0Len, 1)
    expect(buildDonutSegments([], circumference)).toEqual([])
  })

  it('computes volume chart geometry helpers cleanly', () => {
    const series = [
      { label: '06–09', trips: 140, revenuePhp: 7700 },
      { label: '15–18', trips: 260, revenuePhp: 15600 },
    ]
    expect(findPeakBucketIndex(series, 'trips')).toBe(1)
    expect(findPeakBucketIndex([], 'revenue')).toBe(0)
    expect(computeNiceMaxValue(series, 'trips')).toBeGreaterThanOrEqual(260)

    const ticks = buildGridTicks(300, 'revenue', 16, 148)
    expect(ticks).toHaveLength(5)
    expect(ticks[4]!.label).toContain('₱')

    const slots = buildBarSlots(series, 'trips', 1, 300, {
      padLeft: 52,
      padTop: 16,
      plotWidth: 532,
      plotHeight: 148,
    })
    expect(slots).toHaveLength(2)
    expect(slots[1]!.isHighlighted).toBe(true)
    expect(buildTrendPath(slots)).toMatch(/^M .+ L .+$/)
  })

  it('turns the server overview into KPIs, chart buckets and dispatch shares', () => {
    const dataset = toDashboardDataset(overviewPayload('7d'))

    expect(dataset.totalTrips).toBe(40)
    expect(dataset.completedTrips).toBe(30)
    expect(dataset.tripsDelta).toBe('+25%')
    expect(dataset.revenueCentavos).toBe(900000)
    expect(dataset.revenueDelta).toBe('-10%')
    expect(dataset.completionRate).toBe('83.3%')
    expect(dataset.completionDelta).toBe('+8.3 pts')
    expect(dataset.onlineDrivers).toBe(5)
    expect(dataset.series[2]).toEqual({ label: 'Fri', trips: 12, revenuePhp: 1000 })
    expect(dataset.bookingMix.map((slice) => [slice.count, slice.percent])).toEqual([
      [30, 75],
      [10, 25],
    ])
    expect(dataset.statusMix.reduce((sum, item) => sum + item.count, 0)).toBe(40)
    expect(dataset.statusMix[3]).toMatchObject({ key: 'cancelled', share: '15.0%' })
  })

  it('shows quiet periods without invented changes', () => {
    const dataset = toDashboardDataset(overviewPayload('today'))

    expect(formatChange(0, 0)).toBe('0%')
    expect(formatChange(3, 0)).toBe('New')
    expect(dataset.completionRate).toBe('—')
    expect(dataset.completionDelta).toBe('')
    expect(dataset.bookingMix.every((slice) => slice.percent === 0)).toBe(true)
  })

  it('loads the selected range from the server and reloads when it changes', async () => {
    const urls: string[] = []
    vi.stubGlobal(
      'fetch',
      vi.fn(async (input: RequestInfo | URL) => {
        const url = String(input)
        urls.push(url)
        const range = new URL(url, 'http://localhost').searchParams.get(
          'range',
        ) as DashboardTimeframe
        return new Response(JSON.stringify(overviewPayload(range)), { status: 200 })
      }),
    )
    const timeframe = ref<DashboardTimeframe>('today')
    const scope = effectScope()
    const metrics = scope.run(() => useOverviewMetrics(timeframe))!
    await flushPromises()

    expect(urls[0]).toMatch(/\/v1\/admin\/overview\?range=today$/)
    expect(metrics.kpis.value[0]!.label).toBe('Trips Today')
    expect(metrics.kpis.value[1]!.value).toBe('2')

    timeframe.value = '7d'
    await flushPromises()
    expect(metrics.kpis.value[0]!.label).toBe('Total Trips')
    expect(metrics.totalTrips.value).toBe(40)
    expect(metrics.totalRevenueCentavos.value).toBe(900000)
    scope.stop()
  })
})
