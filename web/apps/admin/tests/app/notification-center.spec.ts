import { beforeEach, describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { nextTick } from 'vue'
import NotificationCenter from '@/app/layouts/NotificationCenter.vue'
import { useAttentionQueue } from '@/app/navigation/use-attention-queue'
import { startSessionForTesting } from '@/core/auth/auth-session'
import { resetDocumentsForTesting } from '@/features/documents'
import { resetPaymentsForTesting } from '@/features/payments'
import { resetSettingsForTesting } from '@/features/settings'
import { resetSupportForTesting } from '@/features/support'
import { resetTripsForTesting, useSosAlerts } from '@/features/trips'
import { resetUsersForTesting } from '@/features/users'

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
    resetSettingsForTesting()
    resetUsersForTesting()
    resetDocumentsForTesting()
    resetPaymentsForTesting()
    resetTripsForTesting()
    resetSupportForTesting()
  })

  it('sums open queue items into the trigger badge and marks urgent alerts', () => {
    const { queue } = useAttentionQueue()
    const expected = queue.value.reduce((sum, item) => sum + item.count, 0)
    const wrapper = mountCenter()

    const count = wrapper.find('[data-test="notification-count"]')
    expect(count.text()).toBe(String(expected))
    expect(count.classes()).toContain('bg-rose-600')
    wrapper.unmount()
  })

  it('lists queues with links when opened and closes on Escape', async () => {
    const wrapper = mountCenter()
    const trigger = wrapper.find('[data-test="notification-trigger"]')

    await trigger.trigger('click')
    expect(trigger.attributes('aria-expanded')).toBe('true')
    const links = wrapper
      .findAll('a')
      .map((anchor) => ({ text: anchor.text(), href: anchor.attributes('href') }))
    expect(links.some((link) => link.href === '/trips/sos-alerts')).toBe(true)
    expect(links.some((link) => link.href === '/payments/topups')).toBe(true)

    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    await nextTick()
    expect(trigger.attributes('aria-expanded')).toBe('false')
    expect(document.activeElement).toBe(trigger.element)
    wrapper.unmount()
  })

  it('omits queues the signed-in role cannot open', async () => {
    startSessionForTesting('support')
    const wrapper = mountCenter()

    await wrapper.find('[data-test="notification-trigger"]').trigger('click')
    const hrefs = wrapper.findAll('a').map((anchor) => anchor.attributes('href'))
    expect(hrefs).not.toContain('/payments/topups')
    expect(hrefs).not.toContain('/payments/settlements')
    expect(hrefs).toContain('/support/tickets')
    wrapper.unmount()
  })

  it('switches to a neutral badge once no SOS alert is active', () => {
    const { alerts, resolveAlert } = useSosAlerts()
    for (const alert of alerts.value.filter((entry) => entry.status === 'Active')) {
      resolveAlert(alert.id, 'Rider confirmed safe')
    }
    const wrapper = mountCenter()
    expect(wrapper.find('[data-test="notification-count"]').classes()).toContain('bg-neutral-900')
    wrapper.unmount()
  })
})
