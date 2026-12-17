import { defineComponent, ref } from 'vue'
import { describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { useEscapeKey } from '@/shared/composables/use-escape-key'

describe('useEscapeKey', () => {
  it('invokes handler on Escape only while enabled and removes listener on unmount', async () => {
    const onEscape = vi.fn()
    const enabled = ref(false)

    const Harness = defineComponent({
      setup() {
        useEscapeKey(enabled, onEscape)
        return {}
      },
      template: '<div />',
    })

    const wrapper = mount(Harness)
    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    expect(onEscape).not.toHaveBeenCalled()

    enabled.value = true
    await wrapper.vm.$nextTick()
    const prevented = new KeyboardEvent('keydown', { key: 'Escape', cancelable: true })
    prevented.preventDefault()
    window.dispatchEvent(prevented)
    expect(onEscape).not.toHaveBeenCalled()

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    expect(onEscape).toHaveBeenCalledTimes(1)

    wrapper.unmount()
    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    expect(onEscape).toHaveBeenCalledTimes(1)
  })

  it('closes only the most recently activated handler when stacked modals are open', async () => {
    const closeBase = vi.fn()
    const closeTop = vi.fn()
    const baseOpen = ref(false)
    const topOpen = ref(false)

    const Harness = defineComponent({
      setup() {
        useEscapeKey(topOpen, closeTop)
        useEscapeKey(baseOpen, closeBase)
        return {}
      },
      template: '<div />',
    })

    const wrapper = mount(Harness)
    baseOpen.value = true
    topOpen.value = true
    await wrapper.vm.$nextTick()

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', cancelable: true }))
    expect(closeTop).toHaveBeenCalledTimes(1)
    expect(closeBase).not.toHaveBeenCalled()

    topOpen.value = false
    await wrapper.vm.$nextTick()

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape', cancelable: true }))
    expect(closeBase).toHaveBeenCalledTimes(1)

    wrapper.unmount()
  })
})
