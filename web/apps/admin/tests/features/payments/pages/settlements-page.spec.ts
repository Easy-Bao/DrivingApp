import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import SettlementsPage from '@/features/payments/pages/SettlementsPage.vue'
import { installFakePaymentsServer, settlementPayload } from '../../../support/fake-payments-server'

const mockPush = vi.fn()

vi.mock('vue-router', () => ({
  useRouter: () => ({ push: mockPush }),
}))

describe('payments/settlements page', () => {
  it('opens on settlements that need review and shows every status on request', async () => {
    installFakePaymentsServer({
      settlements: [
        settlementPayload(),
        settlementPayload({
          id: 17,
          reference: '7016-0042',
          cash_outcome: 'paid',
          payment_status: 'paid',
          cash_received_amount: 8000,
        }),
        settlementPayload({ id: 18, ride_status: 'cancelled', cash_outcome: 'unpaid' }),
      ],
    })
    const wrapper = mount(SettlementsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('STL-16')
    expect(wrapper.text()).not.toContain('STL-17')
    expect(wrapper.text()).toContain('Unconfirmed Cash (1)')
    expect(wrapper.text()).toContain('₱30.00')
    expect(wrapper.text()).toContain('₱12.00')

    await wrapper.find('button[aria-label="Filter by settlement status"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'All Statuses')!
      .trigger('click')
    expect(wrapper.text()).toContain('STL-17')
    expect(wrapper.text()).toContain('Cancelled Trip')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Review')!
      .trigger('click')
    expect(mockPush).toHaveBeenCalledWith('/payments/settlements/16')
  })

  it('says when nothing needs review', async () => {
    installFakePaymentsServer({
      settlements: [settlementPayload({ cash_outcome: 'paid', payment_status: 'paid' })],
    })
    const wrapper = mount(SettlementsPage)
    await flushPromises()
    expect(wrapper.text()).toContain('Nothing needs review')
  })
})
