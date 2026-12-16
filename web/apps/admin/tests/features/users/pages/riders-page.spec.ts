import { beforeEach, describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import RidersPage from '@/features/users/pages/RidersPage.vue'
import { installFakeAccountsServer, riderPayload } from '../../../support/fake-accounts-server'
import { waitForSearch } from '../../../support/wait-for-search'

describe('RidersPage', () => {
  let server: ReturnType<typeof installFakeAccountsServer>

  beforeEach(() => {
    server = installFakeAccountsServer({
      riders: [
        riderPayload(),
        riderPayload({
          id: 7,
          name: 'Mark Reyes',
          email: 'mark@example.test',
          account_status: 'suspended',
          suspension_reason: 'Abusive messages',
          suspended_at: '2026-12-14T03:00:00Z',
        }),
      ],
    })
  })

  it('filters live riders and shows a suspension reason', async () => {
    const wrapper = mount(RidersPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Althea Villanueva')
    expect(wrapper.text()).toContain('₱315.00')

    await wrapper.find('input[type="text"]').setValue('mark@')
    await waitForSearch()
    expect(server.requests[server.requests.length - 1]).toMatchObject({
      kind: 'riders',
      search: 'mark@',
    })
    expect(wrapper.text()).toContain('Mark Reyes')
    expect(wrapper.text()).not.toContain('Althea Villanueva')

    const inspectBtn = wrapper.findAll('button').find((b) => b.text().trim() === 'Inspect')
    await inspectBtn!.trigger('click')
    expect(wrapper.text()).toContain('Abusive messages')
  })

  it('suspends and reinstates a rider', async () => {
    const wrapper = mount(RidersPage)
    await flushPromises()

    const suspendBtn = wrapper.findAll('button').find((b) => b.text().trim() === 'Suspend')
    await suspendBtn!.trigger('click')
    await wrapper.find('textarea').setValue('Repeated no-shows.')
    const confirmBtn = wrapper.findAll('button').find((b) => b.text().includes('Suspend Rider'))
    await confirmBtn!.trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('Althea Villanueva is suspended and signed out.')

    const reinstateBtn = wrapper.findAll('button').find((b) => b.text().trim() === 'Reinstate')
    await reinstateBtn!.trigger('click')
    const confirmReinstate = wrapper
      .findAll('button')
      .find((b) => b.text().includes('Reinstate Rider'))
    await confirmReinstate!.trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('can book rides again.')
  })
})
