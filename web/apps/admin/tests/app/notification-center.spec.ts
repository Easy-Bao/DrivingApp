import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { nextTick } from 'vue'
import NotificationCenter from '@/app/layouts/NotificationCenter.vue'
import { useAttentionQueue } from '@/app/navigation/use-attention-queue'
import { startSessionForTesting } from '@/core/auth/auth-session'
import { useSosAlerts } from '@/features/trips'
import { settlementPayload } from '../support/fake-payments-server'
import { topUpPayload } from '../support/fake-credits-server'
import { emergencyPayload, installFakeTripsServer } from '../support/fake-trips-server'

vi.mock('vue-router', () => ({
  useRoute: () => ({ path: '/dashboard/overview' }),
}))

function mountCenter() {
  return mount(NotificationCenter, {
    attachTo: document.body,
    global: { stubs: { Icon: { template: '<span />' } } },
  })
}

describe('NotificationCenter', () => {
  beforeEach(() => {
    installFakeTripsServer({
      emergencies: [emergencyPayload()],
      settlements: [settlementPayload()],
      topUps: [topUpPayload()],
    })
  })

  it('sums open queue items into the trigger badge and marks urgent alerts', async () => {
    const { queue } = useAttentionQueue()
    await flushPromises()
    const expected = queue.value.reduce((sum, item) => sum + item.count, 0)
    const wrapper = mountCenter()

    const count = wrapper.find('[data-test="notification-count"]')
    expect(count.text()).toBe(String(expected))
    expect(count.classes()).toContain('bg-rose-600')
    wrapper.unmount()
  })

  it('lists queues with links when opened and closes on Escape', async () => {
    const wrapper = mountCenter()
    await flushPromises()
    const trigger = wrapper.find('[data-test="notification-trigger"]')

    await trigger.trigger('click')
    expect(trigger.attributes('aria-expanded')).toBe('true')
    const links = wrapper
      .findAll('a')
      .map((anchor) => ({ text: anchor.text(), href: anchor.attributes('href') }))
    expect(links.some((link) => link.href === '/trips/sos-alerts')).toBe(true)
    expect(links.some((link) => link.href === '/payments/top-ups')).toBe(true)
    expect(links.some((link) => link.href === '/payments/settlements')).toBe(true)

    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', bubbles: true }))
    await nextTick()
    expect(trigger.attributes('aria-expanded')).toBe('false')
    expect(document.activeElement).toBe(trigger.element)
    wrapper.unmount()
  })

  it('switches to a neutral badge once no SOS alert is active', async () => {
    const { alerts, refresh, resolveAlert } = useSosAlerts()
    await refresh()
    for (const alert of alerts.value.filter((entry) => entry.status === 'Active')) {
      await resolveAlert(alert, 'Rider confirmed safe')
    }
    const wrapper = mountCenter()
    await flushPromises()
    expect(wrapper.find('[data-test="notification-count"]').classes()).toContain('bg-neutral-900')
    wrapper.unmount()
  })
})
