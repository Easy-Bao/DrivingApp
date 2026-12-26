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
          fares_amount: 0,
          last_trip_at: null,
        }),
      ],
    })
    const wrapper = mount(EarningsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).not.toContain('Nora Santos')
    expect(wrapper.text()).toContain('17')
    expect(wrapper.text()).toContain('₱495.00')
    expect(wrapper.text()).not.toContain('Commission')

    await wrapper.find('button[aria-label="Filter drivers by trip activity"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'All Drivers')!
      .trigger('click')
    expect(wrapper.text()).toContain('Nora Santos')
    expect(wrapper.text()).toContain('No trips yet')
  })
})
