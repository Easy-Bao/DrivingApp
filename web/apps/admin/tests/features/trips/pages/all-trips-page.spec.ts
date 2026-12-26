import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import AllTripsPage from '@/features/trips/pages/AllTripsPage.vue'
import { installFakeTripsServer, tripPayload } from '../../../support/fake-trips-server'
import { waitForSearch } from '../../../support/wait-for-search'

describe('AllTripsPage', () => {
  it('filters live trips, opens the timeline and copies the booking ID', async () => {
    installFakeTripsServer({
      trips: [
        tripPayload(),
        tripPayload({
          id: 22,
          reference: '701629644618921',
          status: 'cancelled',
          passenger: { id: 6, name: 'Reynaldo Cruz', phone: '+639170000006' },
          driver: null,
          plate_number: '',
          completed_at: null,
          cancellation: {
            reason: 'driver_no_show',
            responsibility: 'pending_review',
            details: '',
            cancelled_by: 'passenger',
          },
        }),
      ],
      events: [
        {
          id: 1,
          type: 'ride.status_changed',
          from_status: 'arrived',
          to_status: 'in_transit',
          reason: '',
          responsibility: '',
          details: '',
          at: '2026-12-15T01:05:00Z',
          actor_name: 'Brandon Lee',
          actor_role: 'driver',
        },
      ],
    })
    const wrapper = mount(AllTripsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Althea Villanueva')
    expect(wrapper.text()).toContain('Gaisano Mall')
    expect(wrapper.text()).toContain('₱85.50')

    await wrapper.find('input[type="text"]').setValue('Althea')
    await waitForSearch()
    expect(wrapper.text()).toContain('7016…18919')
    expect(wrapper.text()).not.toContain('7016…18921')

    const inlineCopyBtn = wrapper.find('button[aria-label="Copy Booking ID 701629644618919"]')
    await inlineCopyBtn.trigger('click')
    expect(navigator.clipboard.writeText).toHaveBeenCalledWith('701629644618919')

    const viewBtn = wrapper.findAll('button').find((button) => button.text() === 'View Details')
    await viewBtn!.trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Booking ID: 701629644618919')
    expect(wrapper.text()).toContain('Medical Center, Dao')
    expect(wrapper.text()).toContain('4.2 km')
    expect(wrapper.text()).toContain('14 min')
    expect(wrapper.text()).toContain('On the trip')
    expect(wrapper.text()).toContain('Brandon Lee (Driver)')
  })

  it('shows why a cancelled trip ended', async () => {
    installFakeTripsServer({
      trips: [
        tripPayload({
          status: 'cancelled',
          completed_at: null,
          cancellation: {
            reason: 'driver_no_show',
            responsibility: 'pending_review',
            details: 'Waited 10 minutes',
            cancelled_by: 'passenger',
          },
        }),
      ],
    })
    const wrapper = mount(AllTripsPage)
    await flushPromises()
    const viewBtn = wrapper.findAll('button').find((button) => button.text() === 'View Details')
    await viewBtn!.trigger('click')
    await flushPromises()

    expect(wrapper.text()).toContain('Cancelled by rider: Driver no show')
    expect(wrapper.text()).toContain('Responsibility: Needs Review')
    expect(wrapper.text()).toContain('Quoted fare (not collected)')
    expect(wrapper.text()).toContain('Waited 10 minutes')
    expect(wrapper.text()).toContain('No changes recorded yet.')
  })

  it('disables CSV export when there are no matching trips', async () => {
    installFakeTripsServer({ trips: [] })
    const wrapper = mount(AllTripsPage)
    await flushPromises()

    const exportBtn = wrapper.findAll('button').find((button) => button.text().trim() === 'Export')
    expect(exportBtn?.attributes('disabled')).toBeDefined()
    expect(wrapper.text()).toContain('No trips recorded yet')
  })
})
