import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import LostFoundPage from '@/features/support/pages/LostFoundPage.vue'
import type { LostItemReportPayload } from '@/features/support/data/lost-items-api'

function report(overrides: Partial<LostItemReportPayload> = {}): LostItemReportPayload {
  return {
    id: 2,
    ride_id: 40,
    reference: '7016',
    description: 'Black umbrella',
    status: 'pending',
    driver_note: '',
    reported_at: '2026-12-21T04:00:00Z',
    responded_at: null,
    rider: { id: 5, name: 'Ana Reyes', phone: '+639170000011' },
    driver: { id: 6, name: 'Ben Cruz', phone: '+639170000012' },
    pickup: 'Plaza',
    dropoff: 'Port',
    ...overrides,
  }
}

function installFakeLostItemsServer(items: LostItemReportPayload[] | null, hasMore = false) {
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL) => {
      const path = new URL(String(input), window.location.origin).pathname.replace(/^\/api/, '')
      if (path === '/v1/admin/lost-item-reports' && items) return json({ items, has_more: hasMore })
      return json({ message: 'Offline in tests.' }, 503)
    }),
  )
}

describe('support/lost-found page', () => {
  it('lists reports with the driver answer and filters them', async () => {
    installFakeLostItemsServer([
      report(),
      report({
        id: 1,
        reference: '7015',
        description: 'Blue wallet',
        status: 'found',
        driver_note: 'Kept it at the terminal.',
        responded_at: '2026-12-21T05:30:00Z',
        rider: { id: 7, name: 'Carlo Santos', phone: '+639170000013' },
      }),
    ])
    const wrapper = mount(LostFoundPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Waiting on driver: 1')
    expect(wrapper.text()).toContain('Black umbrella')
    expect(wrapper.text()).toContain('Plaza → Port')
    expect(wrapper.text()).toContain('+639170000012')
    expect(wrapper.text()).toContain('Kept it at the terminal.')
    expect(wrapper.findAll('tbody tr')).toHaveLength(2)

    await wrapper.find('input[aria-label="Search lost item reports"]').setValue('wallet')
    await flushPromises()
    expect(wrapper.findAll('tbody tr')).toHaveLength(1)
    expect(wrapper.text()).toContain('Carlo Santos')
    expect(wrapper.text()).not.toContain('Black umbrella')

    await wrapper.find('input[aria-label="Search lost item reports"]').setValue('nothing like this')
    await flushPromises()
    expect(wrapper.text()).toContain('No reports match these filters')
  })

  it('shows the empty state', async () => {
    installFakeLostItemsServer([])
    const empty = mount(LostFoundPage)
    await flushPromises()
    expect(empty.text()).toContain('No lost items reported')
    empty.unmount()
  })

  it('scopes the waiting count and no-match state to loaded reports when results are capped', async () => {
    installFakeLostItemsServer([report()], true)
    const wrapper = mount(LostFoundPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Waiting on driver in loaded reports: 1')
    expect(wrapper.text()).toContain('Search, filters, and counts cover the first 1 reports')

    await wrapper.get('input[aria-label="Search lost item reports"]').setValue('wallet')
    expect(wrapper.text()).toContain('No loaded reports match these filters')
  })

  it('shows a retry banner when reports cannot load', async () => {
    installFakeLostItemsServer(null)
    const wrapper = mount(LostFoundPage)
    await flushPromises()
    expect(wrapper.text()).toContain('Offline in tests.')
    expect(wrapper.text()).not.toContain('Loading lost item reports…')
  })
})
