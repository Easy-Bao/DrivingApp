import { defineComponent, ref } from 'vue'
import { describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import ConfirmDialog from '@/shared/dialogs/ConfirmDialog.vue'

describe('ConfirmDialog', () => {
  it('enforces mandatory reason when configured and emits confirm', async () => {
    const onConfirm = ref(false)
    const Host = defineComponent({
      components: { ConfirmDialog },
      setup() {
        const open = ref(true)
        const reason = ref('')
        return { open, reason, onConfirm }
      },
      template: `
        <ConfirmDialog
          v-model:open="open"
          v-model:reason="reason"
          title="Suspend Driver"
          description="Confirm driver suspension in Pagadian dispatch."
          confirm-label="Suspend Driver"
          :require-reason="true"
          @confirm="onConfirm = true"
        />
      `,
    })

    const wrapper = mount(Host)

    const findConfirmButton = () =>
      wrapper.findAll('button').find((button) => button.text().includes('Suspend Driver'))

    expect(findConfirmButton()?.attributes('disabled')).toBeDefined()

    await wrapper.find('textarea').trigger('blur')
    expect(wrapper.find('[role="alert"]').text()).toBe('Enter a reason to continue.')
    expect(wrapper.find('textarea').attributes('aria-invalid')).toBe('true')

    await wrapper.find('textarea').setValue('Expired LTO restriction A1 license')
    expect(wrapper.find('[role="alert"]').exists()).toBe(false)
    expect(findConfirmButton()?.attributes('disabled')).toBeUndefined()

    await findConfirmButton()?.trigger('click')
    expect(onConfirm.value).toBe(true)
  })

  it('closes on escape key press', async () => {
    const wrapper = mount(ConfirmDialog, {
      props: {
        open: true,
        title: 'Confirm Action',
        description: 'Proceed with operation?',
      },
    })

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    expect(wrapper.emitted('cancel')).toBeTruthy()
    expect(wrapper.emitted('update:open')?.[0]).toEqual([false])
  })

  it('stays open when closeOnConfirm is false and locks dismissal while submitting', async () => {
    const wrapper = mount(ConfirmDialog, {
      props: {
        open: true,
        title: 'Suspend Driver',
        description: 'Suspend this driver account.',
        confirmLabel: 'Suspend Driver',
        submittingLabel: 'Suspending…',
        requireReason: true,
        reason: 'Policy breach',
        closeOnConfirm: false,
        submitting: false,
      },
    })

    const confirmButton = wrapper
      .findAll('button')
      .find((button) => button.text().includes('Suspend Driver'))
    await confirmButton!.trigger('click')
    expect(wrapper.emitted('confirm')).toHaveLength(1)
    expect(wrapper.emitted('update:open')).toBeUndefined()

    await wrapper.setProps({ submitting: true })
    expect(wrapper.text()).toContain('Suspending…')
    expect(wrapper.find('textarea').attributes('disabled')).toBeDefined()

    window.dispatchEvent(new KeyboardEvent('keydown', { key: 'Escape' }))
    expect(wrapper.emitted('cancel')).toBeUndefined()
  })
})
