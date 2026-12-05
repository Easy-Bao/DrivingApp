import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import PlatformArchitectureExplorer from '@/features/platform-architecture/components/PlatformArchitectureExplorer.vue'

describe('PlatformArchitectureExplorer', () => {
  it('renders service nodes and updates selected node detail on click', async () => {
    const wrapper = mount(PlatformArchitectureExplorer)

    expect(wrapper.text()).toContain('API Gateway')
    expect(wrapper.text()).toContain('Core Dispatch')
    expect(wrapper.text()).toContain('Realtime Broker')

    const nodeButtons = wrapper.get('[aria-label="Architecture components"]').findAll('button')
    expect(nodeButtons.length).toBe(3)
    expect(nodeButtons[0]?.attributes('aria-pressed')).toBe('true')
    expect(wrapper.find('button :is(h1, h2, h3, div, p)').exists()).toBe(false)

    const realtimeButton = nodeButtons[2]
    expect(realtimeButton).toBeDefined()
    if (realtimeButton) {
      await realtimeButton.trigger('click')
      expect(realtimeButton.attributes('aria-pressed')).toBe('true')
      expect(wrapper.get('h2').text()).toBe('Realtime Broker')
      expect(wrapper.text()).toContain('90s windows')
    }
  })
})
