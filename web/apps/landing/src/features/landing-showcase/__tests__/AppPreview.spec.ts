import { mount } from '@vue/test-utils'
import { describe, expect, it } from 'vitest'
import {
  PRESET_CORRIDORS,
  calculateFareEstimate,
} from '@/features/fare-estimation/api/fare-estimation.api'
import AppPreview from '@/features/landing-showcase/components/app-preview/AppPreview.vue'
import { PREVIEW_TRIP } from '@/features/landing-showcase/data/appPreview'

function buttonNamed(wrapper: ReturnType<typeof mount>, name: string) {
  const button = wrapper
    .findAll('button')
    .find((candidate) => candidate.text() === name || candidate.attributes('aria-label') === name)
  if (!button) throw new Error(`No button named ${name}`)
  return button
}

describe('AppPreview', () => {
  it('opens on the fare for one passenger', () => {
    const wrapper = mount(AppPreview)

    expect(wrapper.text()).toContain('Total fare')
    expect(wrapper.text()).toContain('1 person')
    expect(wrapper.find('[data-value]').attributes('data-value')).toBe('₱54.00')
    expect(buttonNamed(wrapper, 'Fare').attributes('aria-current')).toBe('step')
  })

  it('shows each app screen when its step is chosen', async () => {
    const wrapper = mount(AppPreview)

    await buttonNamed(wrapper, 'Driver').trigger('click')
    expect(wrapper.text()).toContain('Nearby drivers')
    expect(wrapper.text()).toContain('Choose who picks you up.')

    await buttonNamed(wrapper, 'Ride').trigger('click')
    expect(wrapper.text()).toContain('Driver is on the way')

    await buttonNamed(wrapper, 'Rate').trigger('click')
    expect(wrapper.text()).toContain('How was your ride?')
    expect(buttonNamed(wrapper, 'Rate').attributes('aria-current')).toBe('step')
    expect(buttonNamed(wrapper, 'Fare').attributes('aria-current')).toBeUndefined()
  })

  it('charges every passenger once the ride is paused on its settled fare', async () => {
    const wrapper = mount(AppPreview)

    await buttonNamed(wrapper, 'Pause app preview').trigger('click')
    await buttonNamed(wrapper, 'Fare').trigger('click')

    expect(wrapper.text()).toContain('2 people')
    expect(wrapper.find('[data-value]').attributes('data-value')).toBe('₱108.00')
    expect(buttonNamed(wrapper, 'Play app preview').exists()).toBe(true)
  })

  it('shows the same fare as the fare estimate for that trip', async () => {
    const trip = PRESET_CORRIDORS[0]!
    const estimate = await calculateFareEstimate({
      pickupLocation: trip.pickup,
      destinationLocation: trip.destination,
      rideTier: 'standard',
    })

    expect(PREVIEW_TRIP.farePerPassengerPhp * 100).toBe(estimate.estimatedFareCents)
  })

  it('keeps the drawn phone out of the reading order', () => {
    const wrapper = mount(AppPreview)
    const drawing = wrapper.find('[aria-hidden="true"]')

    expect(drawing.text()).toContain('Total fare')
    expect(drawing.findAll('button, a, input')).toHaveLength(0)
  })
})
