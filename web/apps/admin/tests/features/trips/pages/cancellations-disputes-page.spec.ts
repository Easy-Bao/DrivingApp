import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import CancellationsDisputesPage from '@/features/trips/pages/CancellationsDisputesPage.vue'
import { installFakeTripsServer, tripPayload } from '../../../support/fake-trips-server'

function cancelledTrip(
  id: number,
  responsibility: string,
  cancelledBy: 'passenger' | 'driver' = 'passenger',
) {
  return tripPayload({
    id,
    reference: `70160000000000${id}`,
    status: 'cancelled',
    completed_at: null,
    cancellation: {
      reason: cancelledBy === 'driver' ? 'road_blocked' : 'driver_no_show',
      responsibility,
      details: cancelledBy === 'driver' ? 'Flooded road' : 'Waited 10 minutes',
      cancelled_by: cancelledBy,
    },
  })
}

describe('CancellationsDisputesPage', () => {
  it('shows trips that need a review and saves a decision with accurate credit impact', async () => {
    const server = installFakeTripsServer({
      trips: [
        cancelledTrip(1, 'pending_review', 'passenger'),
        cancelledTrip(2, 'safety_related', 'driver'),
      ],
    })
    const wrapper = mount(CancellationsDisputesPage)
    await flushPromises()

    expect(wrapper.text()).toContain('7016…00001')
    expect(wrapper.find('[title="701600000000001"]').exists()).toBe(true)
    expect(wrapper.text()).not.toContain('7016…00002')
    expect(wrapper.text()).toContain('Rider (Althea Villanueva)')
    expect(wrapper.text()).toContain('Driver no show')
    expect(wrapper.text()).toContain('Needs Review')
    expect(wrapper.text()).not.toContain('Waive')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Review')!
      .trigger('click')
    const save = wrapper.findAll('button').find((b) => b.text() === 'Save Decision')!
    expect(save.attributes('disabled')).toBeDefined()

    await wrapper.find('#dispute-audit-note').trigger('blur')
    expect(wrapper.find('#dispute-audit-note-error').text()).toBe(
      'Enter a note explaining your decision.',
    )
    expect(wrapper.find('#dispute-audit-note').attributes('aria-invalid')).toBe('true')

    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'No 10-credit driver penalty applies, and the 5-credit booking fee is not refunded. Clears this cancellation from the rider’s booking pause.',
    )
    await wrapper.find('#dispute-audit-note').setValue('Driver GPS never reached pickup.')
    await wrapper.find('button[aria-label="Select who is responsible"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'Driver Fault')!
      .trigger('click')
    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'No 10-credit driver penalty applies to rider-cancelled trips. The 5-credit booking fee is not refunded, and this counts as a driver-fault cancellation. Clears this cancellation from the rider’s booking pause.',
    )
    await wrapper.find('form').trigger('submit.prevent')
    await flushPromises()

    expect(server.requests[0]).toMatchObject({
      path: '/v1/admin/trips/1/cancellation-review',
      body: { responsibility: 'driver_fault', note: 'Driver GPS never reached pickup.' },
    })
    expect(wrapper.text()).toContain('701600000000001 marked Driver Fault.')
    expect(wrapper.text()).toContain('No cancelled trip needs a review.')
  })

  it('explains driver cancellation penalty refund vs retention accurately', async () => {
    installFakeTripsServer({
      trips: [cancelledTrip(3, 'pending_review', 'driver')],
    })
    const wrapper = mount(CancellationsDisputesPage)
    await flushPromises()

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Review')!
      .trigger('click')

    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'Refunds the 10-credit cancellation penalty (if charged) to the driver. The 5-credit booking fee is not refunded.',
    )
    await wrapper.find('button[aria-label="Select who is responsible"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'Driver Fault')!
      .trigger('click')
    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'The driver keeps the 10-credit cancellation penalty, and the 5-credit booking fee is not refunded.',
    )
  })
})
