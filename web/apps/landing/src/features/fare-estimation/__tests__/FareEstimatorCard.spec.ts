import { RouterLinkStub, mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import FareEstimatorCard from '@/features/fare-estimation/components/FareEstimatorCard.vue'

describe('FareEstimatorCard', () => {
  it('renders fare estimate form and updates selected ride tier', async () => {
    const wrapper = mount(FareEstimatorCard, {
      global: {
        stubs: {
          RouterLink: RouterLinkStub,
        },
      },
    })

    expect(wrapper.find('h2').text()).toBe('Fare Estimate')
    const pickupInput = wrapper.find('#landing-pickup-input')
    expect((pickupInput.element as HTMLInputElement).value).toBe('Agora Public Market, Poblacion')
    expect(wrapper.find('button[type="submit"]').text()).toBe('Estimate')
    expect(wrapper.text()).toContain('Open App')
    expect(wrapper.text()).toContain('Calculated locally, not a live quote.')

    const tierRadios = wrapper.findAll('[role="radio"]')
    expect(tierRadios.length).toBe(3)
    const uphillRadio = tierRadios[1]
    expect(uphillRadio).toBeDefined()
    if (uphillRadio) {
      await uphillRadio.trigger('click')
      expect(uphillRadio.attributes('aria-checked')).toBe('true')
    }
  })

  it('moves focus and selection with arrow keys and wraps at the group ends', async () => {
    const wrapper = mount(FareEstimatorCard, {
      attachTo: document.body,
      global: { stubs: { RouterLink: RouterLinkStub } },
    })
    try {
      const first = wrapper.get<HTMLButtonElement>('[role="radio"]:first-child')
      const last = wrapper.get<HTMLButtonElement>('[role="radio"]:last-child')
      expect(first.attributes('tabindex')).toBe('0')
      expect(last.attributes('tabindex')).toBe('-1')
      first.element.focus()

      await first.trigger('keydown', { key: 'ArrowLeft' })
      expect(document.activeElement).toBe(last.element)
      expect(last.attributes('aria-checked')).toBe('true')
      expect(last.attributes('tabindex')).toBe('0')
      expect(first.attributes('tabindex')).toBe('-1')

      await last.trigger('keydown', { key: 'ArrowDown' })
      expect(document.activeElement).toBe(first.element)
      expect(first.attributes('aria-checked')).toBe('true')
      expect(first.attributes('tabindex')).toBe('0')
      expect(wrapper.get('[role="status"]').text()).toContain('Fare preview:')
    } finally {
      wrapper.unmount()
    }
  })
})
