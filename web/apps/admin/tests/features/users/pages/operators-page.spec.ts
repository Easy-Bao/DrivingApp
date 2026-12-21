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

  it('adds an operator from the form and explains mistakes before sending', async () => {
    const server = installFakeAccountsServer({
      operators: [operatorPayload({ id: 9, name: 'Ops Admin', is_you: true })],
    })
    const wrapper = mount(OperatorsPage, { attachTo: document.body })
    await flushPromises()

    const open = wrapper.findAll('button').find((item) => item.text() === 'Add Operator')
    await open!.trigger('click')
    const fill = (id: string, value: string) => {
      const input = document.body.querySelector(`#${id}`) as HTMLInputElement
      input.value = value
      input.dispatchEvent(new Event('input'))
    }
    const submit = async () => {
      ;(document.body.querySelector('#add-operator-form') as HTMLFormElement).dispatchEvent(
        new Event('submit'),
      )
      await flushPromises()
    }

    fill('operator-name', '  Maria   Santos ')
    fill('operator-email', 'Maria@Example.TEST')
    fill('operator-phone', '0917 123 4568')
    fill('operator-password', 'short')
    await submit()
    expect(document.body.querySelector('[role="alert"]')?.textContent).toContain(
      'at least 8 characters',
    )
    expect(server.accounts.operators.size).toBe(1)

    fill('operator-password', 'correct-horse')
    await submit()

    const created = server.accounts.operators.get(10)
    expect(created).toMatchObject({
      name: 'Maria Santos',
      email: 'maria@example.test',
      phone: '+639171234568',
    })
    expect(wrapper.text()).toContain('Maria Santos can now sign in to the console.')
    expect(wrapper.text()).toContain('Active: 2 of 2')
    expect(document.body.querySelector('#add-operator-form')).toBeNull()
    wrapper.unmount()
  })
})
