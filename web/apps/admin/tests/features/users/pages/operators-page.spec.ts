import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import OperatorsPage from '@/features/users/pages/OperatorsPage.vue'
import { installFakeAccountsServer, operatorPayload } from '../../../support/fake-accounts-server'

function dialogButton(label: string) {
  return Array.from(document.body.querySelectorAll('button')).find(
    (item) => item.textContent?.trim() === label && item.closest('[role="dialog"]'),
  ) as HTMLButtonElement | undefined
}

describe('admin/operators page', () => {
  it('lists admins, hides actions on your own row and suspends another admin', async () => {
    const server = installFakeAccountsServer({
      operators: [operatorPayload({ id: 9, name: 'Ops Admin', is_you: true }), operatorPayload()],
    })
    const wrapper = mount(OperatorsPage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).toContain('Ops Admin')
    expect(wrapper.text()).toContain('(you)')
    expect(wrapper.text()).toContain('Active: 2 of 2')
    const suspendButtons = wrapper.findAll('button').filter((item) => item.text() === 'Suspend')
    expect(suspendButtons).toHaveLength(1)

    await suspendButtons[0]!.trigger('click')
    const reason = document.body.querySelector('textarea') as HTMLTextAreaElement
    reason.value = 'Left the team'
    reason.dispatchEvent(new Event('input'))
    await flushPromises()
    dialogButton('Suspend')!.click()
    await flushPromises()

    expect(server.accounts.operators.get(12)?.account_status).toBe('suspended')
    expect(wrapper.text()).toContain('Second Admin is suspended and signed out.')
    expect(wrapper.text()).toContain('Left the team')
    expect(wrapper.text()).toContain('Active: 1 of 2')

    const reactivate = wrapper.findAll('button').find((item) => item.text() === 'Reactivate')
    await reactivate!.trigger('click')
    await flushPromises()
    dialogButton('Reactivate')!.click()
    await flushPromises()
    expect(server.accounts.operators.get(12)?.account_status).toBe('active')
    wrapper.unmount()
  })
})
