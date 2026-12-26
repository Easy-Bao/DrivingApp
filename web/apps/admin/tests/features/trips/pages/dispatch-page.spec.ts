import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import DispatchPage from '@/features/trips/pages/DispatchPage.vue'
import { driverPayload } from '../../../support/fake-accounts-server'
import {
  bidSessionPayload,
  installFakeTripsServer,
  tripPayload,
} from '../../../support/fake-trips-server'

describe('DispatchPage', () => {
  it('shows waiting requests, rides underway and who is free', async () => {
    installFakeTripsServer({
      trips: [
        tripPayload({ status: 'arrived', completed_at: null }),
        tripPayload({ id: 30, status: 'completed' }),
      ],
      bidSessions: [bidSessionPayload()],
      drivers: [
        driverPayload(),
        driverPayload({ id: 3, name: 'Danilo Mendoza', plate_number: '4912-NC' }),
        driverPayload({ id: 40, name: 'Offline Olive', online: false }),
      ],
    })
    const wrapper = mount(DispatchPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Clarisse Abella')
    expect(wrapper.text()).toContain('₱60.00')
    expect(wrapper.text()).toContain('Driver at pickup')
    expect(wrapper.text()).toContain('1 free')
    expect(wrapper.text()).toContain('1 on a trip')
    expect(wrapper.text()).toContain('Danilo Mendoza')
    expect(wrapper.text()).toContain('Available')
    expect(wrapper.text()).not.toContain('Offline Olive')
    expect(wrapper.text()).not.toContain('Assign Driver')
  })

  it('says when nothing is happening', async () => {
    installFakeTripsServer()
    const wrapper = mount(DispatchPage)
    await flushPromises()

    expect(wrapper.text()).toContain('No rider is waiting right now.')
    expect(wrapper.text()).toContain('No ride is underway right now.')
    expect(wrapper.text()).toContain('No driver is online right now.')
  })
})
