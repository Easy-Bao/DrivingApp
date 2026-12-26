import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { nextTick } from 'vue'
import { motion } from 'motion-v'
import NotificationCenter from '@/app/layouts/NotificationCenter.vue'
import { useAttentionQueue } from '@/app/navigation/use-attention-queue'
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
    global: {
      stubs: {
        Icon: { template: '<span />' },
      },
    },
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

  it('cascades from category sub-dropdowns into expandable item detail panels with direct actions', async () => {
    const wrapper = mountCenter()
    await flushPromises()

    await wrapper.find('[data-test="notification-trigger"]').trigger('click')

    const sosCategory = wrapper.find('[data-nav-id="sos-alerts"]')
    expect(
      sosCategory.find('[data-test="notification-category-trigger"]').attributes('aria-expanded'),
    ).toBe('true')
    expect(sosCategory.find('[data-test="notification-category-panel"]').exists()).toBe(true)

    const topUpCategory = wrapper.find('[data-nav-id="credit-top-ups"]')
    const topUpCategoryTrigger = topUpCategory.find('[data-test="notification-category-trigger"]')
    expect(topUpCategoryTrigger.attributes('aria-expanded')).toBe('false')
    expect(topUpCategory.text()).toContain('Rodelio Cruz')

    await topUpCategoryTrigger.trigger('click')
    expect(topUpCategoryTrigger.attributes('aria-expanded')).toBe('true')
    expect(topUpCategory.find('[data-test="notification-category-panel"]').exists()).toBe(true)

    const entryTrigger = topUpCategory.find('[data-test="notification-entry-trigger"]')
    expect(entryTrigger.attributes('aria-expanded')).toBe('false')
    await entryTrigger.trigger('click')
    expect(entryTrigger.attributes('aria-expanded')).toBe('true')

    const detailPanel = topUpCategory.find('[data-test="notification-entry-panel"]')
    expect(detailPanel.exists()).toBe(true)
    expect(detailPanel.text()).toContain('TU-ABCD2345')
    expect(detailPanel.text()).toContain('BDO-778')
    expect(detailPanel.text()).toContain('203 credits')

    const primaryAction = detailPanel.find('[data-test="notification-entry-primary-action"]')
    expect(primaryAction.attributes('href')).toBe('/payments/top-ups?q=TU-ABCD2345')
    const secondaryAction = detailPanel.find('[data-test="notification-entry-secondary-action"]')
    expect(secondaryAction.attributes('href')).toBe('/payments/top-up-history?q=%2B639171234567')

    await topUpCategoryTrigger.trigger('click')
    expect(topUpCategoryTrigger.attributes('aria-expanded')).toBe('false')
    expect(topUpCategory.find('[data-test="notification-category-panel"]').exists()).toBe(false)
    wrapper.unmount()
  })

  it('supports priority filtering and expanding or collapsing all category dropdowns', async () => {
    const wrapper = mountCenter()
    await flushPromises()

    await wrapper.find('[data-test="notification-trigger"]').trigger('click')

    await wrapper.find('[data-test="notification-filter-urgent"]').trigger('click')
    expect(wrapper.find('[data-nav-id="sos-alerts"]').exists()).toBe(true)
    expect(wrapper.find('[data-nav-id="credit-top-ups"]').exists()).toBe(false)

    await wrapper.find('[data-test="notification-filter-all"]').trigger('click')
    expect(wrapper.find('[data-nav-id="credit-top-ups"]').exists()).toBe(true)

    const toggleAll = wrapper.find('[data-test="notification-toggle-all"]')
    expect(toggleAll.text()).toBe('Expand all')
    await toggleAll.trigger('click')
    expect(wrapper.findAll('[data-test="notification-category-panel"]')).toHaveLength(3)
    expect(toggleAll.text()).toBe('Collapse all')

    await toggleAll.trigger('click')
    expect(toggleAll.text()).toBe('Expand all')
    expect(wrapper.findAll('[data-test="notification-category-panel"]')).toHaveLength(0)
    wrapper.unmount()
  })

  it('marks notifications read or unread individually and in bulk', async () => {
    const wrapper = mountCenter()
    await flushPromises()

    await wrapper.find('[data-test="notification-trigger"]').trigger('click')
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('3')

    const markAllRead = wrapper.find('[data-test="notification-mark-all-read"]')
    expect(markAllRead.exists()).toBe(true)
    await markAllRead.trigger('click')

    expect(wrapper.find('[data-test="notification-count"]').exists()).toBe(false)
    expect(wrapper.text()).toContain('All read')
    expect(wrapper.find('[data-test="notification-mark-all-read"]').exists()).toBe(false)
    expect(wrapper.find('[data-test="notification-mark-all-unread"]').exists()).toBe(true)

    const sosEntry = wrapper.find('[data-nav-id="sos-alerts"] [data-test="notification-entry"]')
    expect(sosEntry.attributes('data-read')).toBe('true')
    await sosEntry.find('[data-test="notification-entry-read-toggle"]').trigger('click')
    expect(sosEntry.attributes('data-read')).toBe('false')
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('1')
    expect(wrapper.find('[data-test="notification-mark-all-read"]').exists()).toBe(true)
    expect(wrapper.find('[data-test="notification-mark-all-unread"]').exists()).toBe(true)

    await wrapper.find('[data-test="notification-mark-all-unread"]').trigger('click')
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('3')
    expect(wrapper.find('[data-test="notification-mark-all-unread"]').exists()).toBe(false)
    wrapper.unmount()
  })

  it('supports swipe-to-delete, delete button dismissal, and restoring deleted notifications', async () => {
    const wrapper = mountCenter()
    await flushPromises()

    await wrapper.find('[data-test="notification-trigger"]').trigger('click')
    const sosSwipe = wrapper
      .findAllComponents(motion.div)
      .find((candidate) => candidate.attributes('data-test') === 'notification-entry-swipe')
    expect(sosSwipe).toBeDefined()

    const onDragEnd = sosSwipe!.props('onDragEnd') as
      | ((
          event: PointerEvent,
          info: { offset: { x: number; y: number }; velocity: { x: number; y: number } },
        ) => void)
      | undefined
    expect(typeof onDragEnd).toBe('function')

    // Small drag should not delete.
    onDragEnd?.({} as PointerEvent, { offset: { x: -20, y: 0 }, velocity: { x: -10, y: 0 } })
    await nextTick()
    expect(wrapper.find('[data-nav-id="sos-alerts"]').exists()).toBe(true)

    // Swipe past threshold deletes the notification.
    onDragEnd?.({} as PointerEvent, { offset: { x: -96, y: 0 }, velocity: { x: -120, y: 0 } })
    await nextTick()
    expect(wrapper.find('[data-nav-id="sos-alerts"]').exists()).toBe(false)
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('2')

    // Delete via button on another category.
    const topUpCategory = wrapper.find('[data-nav-id="credit-top-ups"]')
    await topUpCategory.find('[data-test="notification-category-trigger"]').trigger('click')
    await topUpCategory.find('[data-test="notification-entry-dismiss"]').trigger('click')
    expect(wrapper.find('[data-nav-id="credit-top-ups"]').exists()).toBe(false)
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('1')

    // Restore brings deleted notifications back.
    const restoreBtn = wrapper.find('[data-test="notification-restore-dismissed"]')
    expect(restoreBtn.exists()).toBe(true)
    await restoreBtn.trigger('click')
    expect(wrapper.find('[data-nav-id="sos-alerts"]').exists()).toBe(true)
    expect(wrapper.find('[data-nav-id="credit-top-ups"]').exists()).toBe(true)
    expect(wrapper.find('[data-test="notification-count"]').text()).toBe('3')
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
