import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import BiddingPage from '@/features/trips/pages/BiddingSessionsPage.vue'
import { bidSessionPayload, installFakeTripsServer } from '../../../support/fake-trips-server'

describe('BiddingPage', () => {
  it('lists live sessions and shows driver offers', async () => {
    installFakeTripsServer({
      bidSessions: [
        bidSessionPayload(),
        bidSessionPayload({
          id: 66,
          reference: '701671386422853',
          status: 'accepted',
          passenger: { id: 8, name: 'Mark Reyes', phone: '+639170000008' },
          target_driver: { id: 3, name: 'Danilo Mendoza', phone: '' },
          offers: [],
        }),
      ],
    })
    const wrapper = mount(BiddingPage)
    await flushPromises()

    expect(wrapper.text()).toContain('BID-67')
    expect(wrapper.text()).toContain('Clarisse Abella')
    expect(wrapper.text()).toContain('Open: 1')
    expect(wrapper.text()).toContain('Matched: 100%')
    expect(wrapper.text()).toContain('Asked Danilo Mendoza')
    expect(wrapper.text()).not.toContain('Close Bid')

    const viewBtn = wrapper.findAll('button').find((b) => b.text() === 'View Offers')
    await viewBtn!.trigger('click')
    expect(wrapper.text()).toContain('Bid Session BID-67')
    expect(wrapper.text()).toContain('Danilo Mendoza · ₱65.00')
    expect(wrapper.text()).toContain('4912-NC')
    expect(wrapper.text()).toContain('Near the blue gate')
  })

  it('searches every session and loads older ones', async () => {
    installFakeTripsServer({
      pageSize: 1,
      bidSessions: [
        bidSessionPayload(),
        bidSessionPayload({
          id: 12,
          reference: '701600000000012',
          passenger: { id: 8, name: 'Mark Reyes', phone: '+639170000008' },
        }),
      ],
    })
    const wrapper = mount(BiddingPage)
    await flushPromises()
    expect(wrapper.findAll('tbody tr')).toHaveLength(1)
    expect(wrapper.text()).not.toContain('Mark Reyes')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Load more')!
      .trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('Mark Reyes')
    expect(wrapper.text()).toContain('Clarisse Abella')

    await wrapper.find('input[aria-label="Search bidding sessions"]').setValue('mark')
    await vi.waitFor(() => expect(wrapper.text()).not.toContain('Clarisse Abella'))
    expect(wrapper.text()).toContain('Mark Reyes')
  })

  it('treats an open session past its expiry as expired', async () => {
    installFakeTripsServer({
      bidSessions: [bidSessionPayload({ expires_at: '2020-01-01T00:00:00Z' })],
    })
    const wrapper = mount(BiddingPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Open: 0')
    expect(wrapper.text()).toContain('Expired')
  })
})
