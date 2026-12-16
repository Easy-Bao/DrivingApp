import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import DriverApplicationsPage from '@/features/users/pages/DriverApplicationsPage.vue'
import {
  applicationDocument,
  applicationPayload,
  installFakeApplicationServer,
} from '../../../support/fake-application-server'

const push = vi.fn()

vi.mock('vue-router', () => ({
  useRouter: () => ({ push }),
}))

describe('DriverApplicationsPage', () => {
  it('lists applications with document progress and filters by status', async () => {
    installFakeApplicationServer([
      applicationPayload(),
      applicationPayload({
        driver_id: 41,
        name: 'Danilo Mendoza',
        status: 'needs_reupload',
        documents: [applicationDocument(21, 'driver_license', 'rejected')],
      }),
    ])
    const wrapper = mount(DriverApplicationsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('DRV-32')
    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).toContain('brandon@example.test')
    expect(wrapper.text()).toContain('0 of 3 approved')
    expect(wrapper.text()).toContain('3 of 3 uploaded · 3 pending')
    expect(wrapper.text()).toContain('Needs Re-upload')
    expect(wrapper.text()).toContain('Pending: 1')

    await wrapper.find('input').setValue('danilo')
    expect(wrapper.text()).not.toContain('Brandon Lee')

    await wrapper.find('input').setValue('')
    const review = wrapper.findAll('button').find((b) => b.text() === 'Review Application')
    await review!.trigger('click')
    expect(push).toHaveBeenCalledWith('/users/driver-applications/32')
  })
})
