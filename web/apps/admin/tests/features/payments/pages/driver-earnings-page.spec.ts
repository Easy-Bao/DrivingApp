import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import EarningsPage from '@/features/payments/pages/DriverEarningsPage.vue'
import {
  driverEarningsPayload,
  installFakePaymentsServer,
} from '../../../support/fake-payments-server'

describe('payments/earnings page', () => {
  it('shows live earnings for drivers with trips by default', async () => {
    installFakePaymentsServer({
      earnings: [
        driverEarningsPayload(),
        driverEarningsPayload({
          driver_id: 32,
          name: 'Nora Santos',
          completed_trips: 0,
          paid_trips: 0,
          gross_paid: 0,
          commission_paid: 0,
          payout_paid: 0,
          unconfirmed_trips: 0,
          unconfirmed_amount: 0,
          last_trip_at: null,
        }),
      ],
    })
    const wrapper = mount(EarningsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).not.toContain('Nora Santos')
    expect(wrapper.text()).toContain('6 / 17')
    expect(wrapper.text()).toContain('₱171.68')
    expect(wrapper.text()).toContain('₱145.96')
    expect(wrapper.text()).toContain('11 · ₱323.32')

    await wrapper.find('button[aria-label="Filter drivers by trip activity"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'All Drivers')!
      .trigger('click')
    expect(wrapper.text()).toContain('Nora Santos')
    expect(wrapper.text()).toContain('No trips yet')
  })
})
