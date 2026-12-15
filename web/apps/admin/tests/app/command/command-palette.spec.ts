import { beforeEach, describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { reactive } from 'vue'
import CommandPalette from '@/app/command/CommandPalette.vue'
import { useRecentPages } from '@/app/command/use-recent-pages'
import { startSessionForTesting } from '@/core/auth/auth-session'

const mockPush = vi.fn()
const mockRoute = reactive({ path: '/dashboard/overview' })

vi.mock('vue-router', () => ({
  useRoute: () => mockRoute,
  useRouter: () => ({ push: mockPush }),
}))

function mountPalette(open = true) {
  return mount(CommandPalette, {
    props: { open, 'onUpdate:open': vi.fn() },
    attachTo: document.body,
    global: { stubs: { Icon: { template: '<span />' } } },
  })
}

function lastOpenEmit(wrapper: ReturnType<typeof mountPalette>): unknown[] | undefined {
  const emitted = wrapper.emitted('update:open') ?? []
  return emitted[emitted.length - 1]
}

describe('CommandPalette', () => {
  beforeEach(() => {
    Element.prototype.scrollIntoView = vi.fn()
    mockPush.mockClear()
    mockRoute.path = '/dashboard/overview'
    useRecentPages().clearRecentPages()
  })

  it('toggles open with the platform shortcut', async () => {
    const wrapper = mountPalette(false)
    expect(wrapper.find('[data-test="command-palette"]').exists()).toBe(false)

    document.dispatchEvent(new KeyboardEvent('keydown', { key: 'k', ctrlKey: true }))
    expect(wrapper.emitted('update:open')?.[0]).toEqual([true])
    wrapper.unmount()
  })

  it('filters pages and opens the highlighted result with Enter', async () => {
    const wrapper = mountPalette()
    const input = wrapper.find('input[role="combobox"]')

    await input.setValue('settle')
    const options = wrapper.findAll('[role="option"]')
    expect(options[0]?.text()).toContain('Settlements')

    await wrapper.find('[role="dialog"]').trigger('keydown', { key: 'Enter' })
    expect(mockPush).toHaveBeenCalledWith('/payments/settlements')
    expect(lastOpenEmit(wrapper)).toEqual([false])
    wrapper.unmount()
  })

  it('moves the active option with arrow keys and closes on Escape', async () => {
    const wrapper = mountPalette()
    await wrapper.find('input[role="combobox"]').setValue('report')
    const dialog = wrapper.find('[role="dialog"]')

    await dialog.trigger('keydown', { key: 'ArrowDown' })
    const selected = wrapper
      .findAll('[role="option"]')
      .map((option) => option.attributes('aria-selected'))
    expect(selected[1]).toBe('true')

    await dialog.trigger('keydown', { key: 'Escape' })
    expect(lastOpenEmit(wrapper)).toEqual([false])
    wrapper.unmount()
  })

  it('hides pages outside the operator role and shows a no-match message', async () => {
    startSessionForTesting('support')
    const wrapper = mountPalette()
    const input = wrapper.find('input[role="combobox"]')

    await input.setValue('fare configuration')
    expect(wrapper.findAll('[role="option"]')).toHaveLength(0)
    expect(wrapper.text()).toContain('No pages match "fare configuration"')
    wrapper.unmount()
  })

  it('lists recently visited pages first when the query is empty', async () => {
    mockRoute.path = '/users/drivers'
    const wrapper = mountPalette()
    const groups = wrapper.findAll('[role="group"]')
    expect(groups[0]?.attributes('aria-label')).toBe('Recent')
    expect(groups[0]?.text()).toContain('Drivers')
    wrapper.unmount()
  })
})
