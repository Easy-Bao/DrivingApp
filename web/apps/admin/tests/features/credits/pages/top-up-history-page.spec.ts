import { reactive } from 'vue'
import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { routeLocationKey } from 'vue-router'
import TopUpHistoryPage from '@/features/credits/pages/TopUpHistoryPage.vue'
import { installFakeCreditsServer, topUpPayload } from '../../../support/fake-credits-server'
import { waitForSearch } from '../../../support/wait-for-search'

function bodyButton(text: string) {
  return Array.from(document.body.querySelectorAll('button')).find(
    (candidate) => candidate.textContent?.trim() === text,
  ) as HTMLButtonElement | undefined
}

describe('TopUpHistoryPage', () => {
  const sampleRecords = [
    topUpPayload({
      id: 10,
      reference: 'TU-PEND0001',
      status: 'pending',
      amount: 100,
      driver: { id: 40, name: 'Pending Driver', phone: '+639170000001', balance: 5 },
    }),
    topUpPayload({
      id: 11,
      reference: 'TU-APPR0002',
      status: 'approved',
      amount: 500,
      payer_reference: 'BPI-9921',
      reviewed_at: '2026-12-16T04:15:00Z',
      reviewer_name: 'Maria Finance',
      driver: { id: 41, name: 'Rodelio Cruz', phone: '+639171234567', balance: 503 },
    }),
    topUpPayload({
      id: 12,
      reference: 'TU-REJT0003',
      status: 'rejected',
      amount: 300,
      payer_reference: 'GCASH-404',
      rejection_reason: 'Screenshot is unclear. Upload the full receipt.',
      reviewed_at: '2026-12-16T05:30:00Z',
      reviewer_name: 'Ops Admin',
      driver: { id: 42, name: 'Elena Santos', phone: '+639189876543', balance: 20 },
    }),
  ]

  it('lists approved and rejected top-ups without pending entries and filters by decision', async () => {
    const server = installFakeCreditsServer(sampleRecords)
    const wrapper = mount(TopUpHistoryPage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).not.toContain('TU-PEND0001')
    expect(wrapper.text()).toContain('TU-APPR0002')
    expect(wrapper.text()).toContain('Rodelio Cruz')
    expect(wrapper.text()).toContain('+500 credits')
    expect(wrapper.text()).toContain('Maria Finance')
    expect(wrapper.text()).toContain('TU-REJT0003')
    expect(wrapper.text()).toContain('Elena Santos')
    expect(wrapper.text()).toContain('Screenshot is unclear. Upload the full receipt.')
    expect(wrapper.text()).toContain('Ops Admin')
    expect(wrapper.text()).toContain('Pending queue (1)')

    bodyButton('Approved')!.click()
    await flushPromises()
    expect(server.calls[server.calls.length - 1]?.search.get('status')).toBe('approved')
    expect(wrapper.text()).toContain('TU-APPR0002')
    expect(wrapper.text()).not.toContain('TU-REJT0003')

    bodyButton('Rejected')!.click()
    await flushPromises()
    expect(server.calls[server.calls.length - 1]?.search.get('status')).toBe('rejected')
    expect(wrapper.text()).toContain('TU-REJT0003')
    expect(wrapper.text()).not.toContain('TU-APPR0002')

    wrapper.unmount()
  })

  it('opens receipt details and filters history down to a single driver', async () => {
    const server = installFakeCreditsServer(sampleRecords)
    const wrapper = mount(TopUpHistoryPage, { attachTo: document.body })
    await flushPromises()

    const viewButtons = wrapper.findAll('button').filter((btn) => btn.text().trim() === 'View')
    expect(viewButtons).toHaveLength(2)
    await viewButtons[1]!.trigger('click')
    await flushPromises()

    expect(server.calls.some((call) => call.path === '/v1/admin/credits/top-ups/12/proof')).toBe(
      true,
    )
    expect(document.body.textContent).toContain('Screenshot is unclear. Upload the full receipt.')
    expect(document.body.querySelector('img[alt="Payment screenshot for TU-REJT0003"]')).not.toBe(
      null,
    )

    bodyButton('Filter driver history')!.click()
    await waitForSearch()
    expect(wrapper.text()).toContain('TU-REJT0003')
    expect(wrapper.text()).not.toContain('TU-APPR0002')

    bodyButton('Export CSV')!.click()
    expect(URL.createObjectURL).toHaveBeenCalled()
    wrapper.unmount()
  })

  it('applies initial search and decision query parameters from the route', async () => {
    const server = installFakeCreditsServer(sampleRecords)
    const fakeRoute = reactive({
      path: '/payments/top-up-history',
      query: { q: '+639189876543', status: 'rejected' },
    })
    const wrapper = mount(TopUpHistoryPage, {
      attachTo: document.body,
      global: {
        provide: {
          [routeLocationKey as symbol]: fakeRoute,
        },
      },
    })
    await flushPromises()

    const historyCall = server.calls.find(
      (call) =>
        call.path === '/v1/admin/credits/top-ups' && call.search.get('status') === 'rejected',
    )
    expect(historyCall?.search.get('q')).toBe('+639189876543')
    expect(wrapper.text()).toContain('TU-REJT0003')
    expect(wrapper.text()).not.toContain('TU-APPR0002')
    wrapper.unmount()
  })
})
