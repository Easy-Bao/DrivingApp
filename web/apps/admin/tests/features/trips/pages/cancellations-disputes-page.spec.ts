import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import CancellationsDisputesPage from '@/features/trips/pages/CancellationsDisputesPage.vue'
import { installFakeTripsServer, tripPayload } from '../../../support/fake-trips-server'

function cancelledTrip(id: number, responsibility: string) {
  return tripPayload({
    id,
    reference: `70160000000000${id}`,
    status: 'cancelled',
    completed_at: null,
    cancellation: {
      reason: 'driver_no_show',
      responsibility,
      details: 'Waited 10 minutes',
      cancelled_by: 'passenger',
    },
  })
}

describe('CancellationsDisputesPage', () => {
  it('shows trips that need a review and saves a decision with a note', async () => {
    const server = installFakeTripsServer({
      trips: [cancelledTrip(1, 'pending_review'), cancelledTrip(2, 'safety_related')],
    })
    const wrapper = mount(CancellationsDisputesPage)
    await flushPromises()

    expect(wrapper.text()).toContain('701600000000001')
    expect(wrapper.text()).not.toContain('701600000000002')
    expect(wrapper.text()).toContain('Rider (Althea Villanueva)')
    expect(wrapper.text()).toContain('Driver no show')
    expect(wrapper.text()).toContain('Needs review: 1')
    expect(wrapper.text()).not.toContain('Waive')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Review')!
      .trigger('click')
    const save = wrapper.findAll('button').find((b) => b.text() === 'Save Decision')!
    expect(save.attributes('disabled')).toBeDefined()

    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'Any cancellation penalty goes back to the driver.',
    )
    await wrapper.find('#dispute-audit-note').setValue('Driver GPS never reached pickup.')
    await wrapper.find('button[aria-label="Select who is responsible"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'Driver Fault')!
      .trigger('click')
    expect(wrapper.find('#dispute-credit-outcome').text()).toBe(
      'The driver keeps the 10 credit cancellation penalty.',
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
})
