import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import DriverAppPreview from '@/features/landing-showcase/components/driver-preview/DriverAppPreview.vue'

describe('DriverAppPreview', () => {
  it('opens on a ride request the driver can accept or decline', () => {
    const wrapper = mount(DriverAppPreview)

    expect(wrapper.text()).toContain('New ride request')
    expect(wrapper.text()).toContain('₱108.00')
    expect(wrapper.text()).toContain('Accept ride')
    expect(wrapper.text()).toContain('Decline')
  })

  it('shows each driver screen when its step is chosen', async () => {
    const wrapper = mount(DriverAppPreview)
    const choose = (name: string) =>
      wrapper
        .findAll('button')
        .find((button) => button.text() === name)!
        .trigger('click')

    await choose('Pickup')
    expect(wrapper.text()).toContain('Head to pickup')
    await choose('Trip')
    expect(wrapper.text()).toContain('Head to destination')
    await choose('Paid')
    expect(wrapper.text()).toContain('Trip completed')
    expect(wrapper.text()).toContain('Cash fare to collect')
  })

  it('names its controls apart from the passenger preview', () => {
    const wrapper = mount(DriverAppPreview)
    expect(wrapper.find('[role="group"]').attributes('aria-label')).toBe('Driver app preview')
    expect(wrapper.find('[aria-label="Pause driver app preview"]').exists()).toBe(true)
  })
})
