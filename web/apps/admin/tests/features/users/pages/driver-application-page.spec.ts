import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import DriverApplicationDetailsPage from '@/features/users/pages/DriverApplicationPage.vue'
import {
  applicationPayload,
  installFakeApplicationServer,
} from '../../../support/fake-application-server'

const routeState = { params: { id: '32' } }

vi.mock('vue-router', () => ({
  useRoute: () => routeState,
  useRouter: () => ({ back: vi.fn(), push: vi.fn() }),
  RouterLink: true,
}))

function button(wrapper: ReturnType<typeof mount>, text: string) {
  return wrapper.findAll('button').find((candidate) => candidate.text() === text)
}

describe('DriverApplicationDetailsPage', () => {
  beforeEach(() => {
    routeState.params.id = '32'
  })

  it('shows the applicant and documents and approves with expiry dates', async () => {
    const server = installFakeApplicationServer([applicationPayload()])
    const wrapper = mount(DriverApplicationDetailsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('DRV-32')
    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).toContain('Tricycle')
    expect(wrapper.text()).toContain('Driver license')
    expect(wrapper.text()).toContain('Face photo')

    await wrapper
      .findAll('button')
      .filter((b) => b.text() === 'View')[0]!
      .trigger('click')
    await flushPromises()
    expect(wrapper.find('img[alt="Driver license from Brandon Lee"]').exists()).toBe(true)

    await button(wrapper, 'Approve Application')!.trigger('click')
    expect(button(wrapper, 'Approve and Verify')!.attributes('disabled')).toBeDefined()
    await wrapper.find('[data-test="expiry-driver_license"]').setValue('2029-08-15')
    await wrapper.find('[data-test="expiry-vehicle_registration"]').setValue('2027-03-01')
    await button(wrapper, 'Approve and Verify')!.trigger('click')
    await flushPromises()

    expect(server.reviews).toHaveLength(3)
    expect(wrapper.text()).toContain('Brandon Lee is verified and can go online.')
    expect(wrapper.text()).toContain('Verified. This driver can go online.')
    expect(button(wrapper, 'Approve Application')).toBeUndefined()
  })

  it('rejects one document with a reason', async () => {
    const server = installFakeApplicationServer([applicationPayload()])
    const wrapper = mount(DriverApplicationDetailsPage)
    await flushPromises()

    await wrapper
      .findAll('button')
      .filter((b) => b.text() === 'Reject')[2]!
      .trigger('click')
    expect(button(wrapper, 'Confirm Rejection')!.attributes('disabled')).toBeDefined()
    await wrapper.find('#application-rejection-note').setValue('Remove sunglasses')
    await button(wrapper, 'Confirm Rejection')!.trigger('click')
    await flushPromises()

    expect(server.reviews[0]).toEqual({
      id: 3,
      body: { status: 'rejected', reason: 'Remove sunglasses' },
    })
    expect(wrapper.text()).toContain('Remove sunglasses')
    expect(wrapper.text()).toContain('Waiting for the driver to upload a new copy.')
  })

  it('says when no driver matches the id', async () => {
    routeState.params.id = '999'
    installFakeApplicationServer([applicationPayload()])
    const wrapper = mount(DriverApplicationDetailsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Application Not Found')
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
  })

  it('blocks approving a suspended driver application', async () => {
    installFakeApplicationServer([applicationPayload({ account_status: 'suspended' })])
    const wrapper = mount(DriverApplicationDetailsPage)
    await flushPromises()

    expect(wrapper.find('[role="alert"]').text()).toContain('This account is suspended.')
    expect(button(wrapper, 'Approve Application')).toBeUndefined()
  })

  it('allows approving an individual document from the preview modal and rejects past expiry dates', async () => {
    const server = installFakeApplicationServer([applicationPayload()])
    const wrapper = mount(DriverApplicationDetailsPage)
    await flushPromises()

    await wrapper
      .findAll('button')
      .filter((b) => b.text() === 'View')[0]!
      .trigger('click')
    await flushPromises()

    await wrapper.find('[data-test="viewing-expiry"]').setValue('2020-01-01')
    expect(wrapper.text()).toContain('Expiry date cannot be in the past.')
    expect(button(wrapper, 'Approve Document')!.attributes('disabled')).toBeDefined()

    await wrapper.find('[data-test="viewing-expiry"]').setValue('2029-08-15')
    await button(wrapper, 'Approve Document')!.trigger('click')
    await flushPromises()

    expect(server.reviews).toEqual([
      { id: 1, body: { status: 'approved', expires_on: '2029-08-15' } },
    ])
    expect(wrapper.text()).toContain('Driver license approved for Brandon Lee.')
  })
})
