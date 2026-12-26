import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import OverviewPage from '@/features/dashboard/pages/OverviewPage.vue'
import { overviewPayload } from '../../../support/fake-overview'

function serveOverview(failFirst = false) {
  let calls = 0
  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = new URL(String(input), 'http://localhost')
    if (url.pathname.endsWith('/v1/admin/trips')) {
      return new Response(JSON.stringify({ view: 'all', items: [], has_more: false }), {
        status: 200,
      })
    }
    calls += 1
    if (failFirst && calls === 1) {
      return new Response(JSON.stringify({ message: 'The overview is temporarily unavailable.' }), {
        status: 500,
      })
    }
    const range = url.searchParams.get('range')
    return new Response(JSON.stringify(overviewPayload(range === '7d' ? '7d' : 'today')), {
      status: 200,
    })
  })
  vi.stubGlobal('fetch', fetchMock)
  return { overviewCalls: () => calls }
}

describe('OverviewPage', () => {
  it('shows server figures, switches ranges and keeps the trips table working', async () => {
    serveOverview()
    const wrapper = mount(OverviewPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Trips Today')
    expect(wrapper.text()).toContain('Online Drivers')
    expect(wrapper.text()).toContain('0 trips in progress now')
    expect(wrapper.text()).toContain('Completion Rate')
    expect(wrapper.text()).not.toContain('Peak Window')
    expect(wrapper.text()).toContain('Open Broadcast')
    expect(wrapper.text()).toContain('Chosen Driver')

    const sevenDayBtn = wrapper.findAll('button').find((button) => button.text() === '7 Days')
    await sevenDayBtn!.trigger('click')
    await flushPromises()

    expect(sevenDayBtn!.attributes('aria-pressed')).toBe('true')
    expect(wrapper.text()).toContain('Total Trips')
    expect(wrapper.text()).toContain('Trip Fares')
    expect(wrapper.text()).toContain('+25%')
    expect(wrapper.text()).toContain('-10%')
    expect(wrapper.text()).toContain('83.3%')
    expect(wrapper.text()).toContain('75%')
    expect(wrapper.text()).toContain('3 trips in progress now')
    expect(wrapper.text()).toContain('Peak Window: Fri')

    const tripFareBtn = wrapper.findAll('button').find((button) => button.text() === 'Trip Fare')
    await tripFareBtn!.trigger('click')
    expect(wrapper.text()).toContain('Peak Window: Sun')
    expect(
      wrapper.findAll('svg[aria-label="Trip volume and fares chart"] rect[data-chart-bar]').length,
    ).toBe(7)
    expect(
      wrapper.findAll('svg[aria-label="Trip volume and fares chart"] rect[data-chart-point]')
        .length,
    ).toBe(7)

    expect(wrapper.text()).toContain('Recent Trip Dispatches')
  })

  it('explains a failed load and retries on request', async () => {
    const { overviewCalls } = serveOverview(true)
    const wrapper = mount(OverviewPage)
    await flushPromises()

    expect(wrapper.find('[role="alert"]').text()).toContain(
      'The overview is temporarily unavailable.',
    )
    expect(wrapper.text()).toContain('—')

    const retry = wrapper.findAll('button').find((button) => button.text() === 'Try again')
    await retry!.trigger('click')
    await flushPromises()

    expect(overviewCalls()).toBe(2)
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
  })

  it('surfaces a recent dispatches load error with retry', async () => {
    let tripCalls = 0
    vi.stubGlobal(
      'fetch',
      vi.fn(async (input: RequestInfo | URL) => {
        const url = new URL(String(input), 'http://localhost')
        if (url.pathname.endsWith('/v1/admin/trips')) {
          tripCalls += 1
          if (tripCalls === 1) {
            return new Response(JSON.stringify({ message: 'Recent dispatches timed out.' }), {
              status: 500,
            })
          }
          return new Response(JSON.stringify({ view: 'all', items: [], has_more: false }), {
            status: 200,
          })
        }
        return new Response(JSON.stringify(overviewPayload('today')), { status: 200 })
      }),
    )

    const wrapper = mount(OverviewPage)
    await flushPromises()

    expect(wrapper.find('[role="alert"]').text()).toContain('Recent dispatches timed out.')
    const retryBtn = wrapper.findAll('button').find((button) => button.text() === 'Try again')
    await retryBtn!.trigger('click')
    await flushPromises()

    expect(tripCalls).toBe(2)
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
    expect(wrapper.text()).toContain('No recent dispatches yet')
  })
})
