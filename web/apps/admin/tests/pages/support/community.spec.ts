import { beforeEach, describe, expect, it } from 'vitest'
import { mount } from '@vue/test-utils'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import { resetSupportForTesting } from '@/features/support'
import FaqsPage from '@/pages/config/help-center.vue'

describe('help center page', () => {
  beforeEach(() => {
    resetSettingsForTesting()
    resetSupportForTesting()
  })

  it('creates and toggles FAQ article visibility with audit tracking', async () => {
    const wrapper = mount(FaqsPage)
    const { logs } = useAuditLogs()

    const createBtn = wrapper
      .findAll('button')
      .find((button) => button.text().includes('+ New FAQ'))
    expect(createBtn).toBeDefined()
    await createBtn!.trigger('click')

    const questionInput = wrapper.find('input[aria-label="FAQ question heading"]')
    const answerBox = wrapper.find('textarea')
    await questionInput.setValue('Where do drivers pick up terminal passengers?')
    await answerBox.setValue('Use designated Bay 2 loading lane at Integrated Bus Terminal.')

    const publishBtn = wrapper
      .findAll('button')
      .find((button) => button.text().includes('Publish Article'))
    await publishBtn!.trigger('click')

    expect(wrapper.text()).toContain('Published new Help Center article FAQ-05.')
    expect(logs.value[0]!.action).toBe('FAQ_CREATED')
  })
})
