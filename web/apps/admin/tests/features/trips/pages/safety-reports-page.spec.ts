import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import SafetyReportsPage from '@/features/trips/pages/SafetyReportsPage.vue'
import { installFakeTripsServer, safetyReportPayload } from '../../../support/fake-trips-server'

describe('SafetyReportsPage', () => {
  it('filters live reports by severity and saves a review', async () => {
    const server = installFakeTripsServer({
      reports: [
        safetyReportPayload(),
        safetyReportPayload({
          id: 4,
          category: 'driver_identity_mismatch',
          severity: 'critical',
          description: 'Different person drove.',
        }),
      ],
    })
    const wrapper = mount(SafetyReportsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('RPT-3')
    expect(wrapper.text()).toContain('Driver Identity Mismatch')
    expect(wrapper.text()).toContain('Critical')

    await wrapper.find('button[aria-label="Filter safety reports by severity"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'High')!
      .trigger('click')
    expect(wrapper.text()).not.toContain('RPT-4')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Review')!
      .trigger('click')
    expect(wrapper.text()).toContain('Driver was speeding on the highway.')
    await wrapper.find('#safety-moderation-note').trigger('blur')
    expect(wrapper.find('#safety-moderation-note-error').text()).toBe(
      'Enter a note explaining what was checked.',
    )
    await wrapper.find('#safety-moderation-note').setValue('Warned the driver by phone.')
    await wrapper.find('button[aria-label="Updated moderation status"]').trigger('click')
    await wrapper
      .findAll('[role="option"]')
      .find((option) => option.text() === 'Resolved')!
      .trigger('click')
    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Save Decision')!
      .trigger('click')
    await flushPromises()

    expect(server.reports[0]).toMatchObject({
      status: 'resolved',
      review_note: 'Warned the driver by phone.',
    })
    expect(wrapper.text()).toContain('RPT-3 updated to Resolved.')
  })

  it('searches every report and loads older ones', async () => {
    installFakeTripsServer({
      pageSize: 1,
      reports: [
        safetyReportPayload(),
        safetyReportPayload({ id: 4, description: 'Different person drove.' }),
      ],
    })
    const wrapper = mount(SafetyReportsPage)
    await flushPromises()
    expect(wrapper.text()).not.toContain('RPT-4')

    await wrapper
      .findAll('button')
      .find((button) => button.text() === 'Load more')!
      .trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('RPT-4')

    await wrapper.get('input[type="search"], input[aria-label^="Search"]').setValue('person drove')
    await vi.waitFor(() => expect(wrapper.text()).not.toContain('RPT-3'))
    expect(wrapper.text()).toContain('RPT-4')
  })
})
