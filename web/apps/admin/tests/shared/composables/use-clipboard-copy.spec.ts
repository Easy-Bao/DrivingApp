import { defineComponent } from 'vue'
import { describe, expect, it, vi } from 'vitest'
import { mount } from '@vue/test-utils'
import { COPY_FAILED_MESSAGE, useClipboardCopy } from '@/shared/composables/use-clipboard-copy'

function mountHarness() {
  let state!: ReturnType<typeof useClipboardCopy>
  const wrapper = mount(
    defineComponent({
      setup() {
        state = useClipboardCopy('Copied Booking ID', 1000)
        return {}
      },
      template: '<div />',
    }),
  )
  return { wrapper, state }
}

describe('useClipboardCopy', () => {
  it('confirms a copy and clears the message after the delay', async () => {
    vi.useFakeTimers()
    const { wrapper, state } = mountHarness()

    expect(await state.copy('701629644618921')).toBe(true)
    expect(navigator.clipboard.writeText).toHaveBeenCalledWith('701629644618921')
    expect(state.copied.value).toBe(true)
    expect(state.toastMessage.value).toBe('Copied Booking ID')

    vi.advanceTimersByTime(1000)
    expect(state.copied.value).toBe(false)
    expect(state.toastMessage.value).toBeNull()
    wrapper.unmount()
  })

  it('says so when the browser refuses the copy', async () => {
    vi.mocked(navigator.clipboard.writeText).mockRejectedValueOnce(new Error('denied'))
    const { wrapper, state } = mountHarness()

    expect(await state.copy('701629644618921')).toBe(false)
    expect(state.copied.value).toBe(false)
    expect(state.failed.value).toBe(true)
    expect(state.toastMessage.value).toBe(COPY_FAILED_MESSAGE)
    wrapper.unmount()
  })
})
