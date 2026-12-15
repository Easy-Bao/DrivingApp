import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { resetSettingsForTesting } from '@/features/settings'
import SosAlertsPage from '@/pages/trips/sos-alerts.vue'
import { emergencyPayload, installFakeTripsServer } from '../../support/fake-trips-server'

function serveAlerts() {
  return installFakeTripsServer({
    emergencies: [
      emergencyPayload(),
      emergencyPayload({
        id: 3,
        reason: 'road_hazard',
        details: '',
        critical: false,
        resolution_summary: 'Driver rerouted safely',
        resolved_at: '2026-12-14T03:00:00Z',
        resolver_name: 'Fleet Operator',
      }),
    ],
  })
}

describe('SosAlertsPage', () => {
  it('shows live counts, real call links and resolves an alert', async () => {
    resetSettingsForTesting()
    const server = serveAlerts()
    const wrapper = mount(SosAlertsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('All (2)')
    expect(wrapper.text()).toContain('Active (1)')
    expect(wrapper.text()).toContain('Resolved (1)')
    expect(wrapper.text()).toContain('Medical emergency')
    expect(wrapper.text()).toContain('Rider fainted')
    expect(wrapper.text()).not.toContain('Notify 911')
    const callRider = wrapper.findAll('a').find((link) => link.text() === 'Call Rider')
    expect(callRider?.attributes('href')).toBe('tel:+639358124091')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Resolve')!
      .trigger('click')
    await wrapper.find('[role="dialog"] textarea').setValue('Rider safe at the clinic.')
    await wrapper
      .findAll('[role="dialog"] button')
      .find((b) => b.text() === 'Resolve')!
      .trigger('click')
    await flushPromises()

    expect(server.emergencies[0]?.resolution_summary).toBe('Rider safe at the clinic.')
    expect(wrapper.text()).toContain('Active (0)')
    expect(wrapper.text()).toContain('No active SOS alerts.')

    const resolvedTab = wrapper.findAll('button').find((b) => b.text().includes('Resolved (2)'))
    await resolvedTab!.trigger('click')
    expect(wrapper.text()).toContain('Driver rerouted safely')
  })

  it('opens the trip pickup location and copies its coordinates', async () => {
    serveAlerts()
    const wrapper = mount(SosAlertsPage)
    await flushPromises()

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Location')!
      .trigger('click')
    expect(wrapper.text()).toContain('Trip Location · SOS-6')
    expect(wrapper.text()).toContain('7.8257, 123.4370')
    const mapLink = wrapper.findAll('a').find((link) => link.text() === 'Open in Maps')
    expect(mapLink?.attributes('href')).toContain('query=7.82571,123.43702')

    await wrapper
      .findAll('button')
      .find((b) => b.text().includes('Copy Coordinates'))!
      .trigger('click')
    expect(navigator.clipboard.writeText).toHaveBeenCalledWith('7.8257, 123.4370')
  })
})
