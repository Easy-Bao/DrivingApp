import { beforeEach, describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import DriversPage from '@/pages/users/drivers.vue'
import { driverPayload, installFakeAccountsServer } from '../../support/fake-accounts-server'

describe('users/drivers page', () => {
  beforeEach(() => {
    resetSettingsForTesting()
  })

  it('lists live drivers and suspends one with a reason', async () => {
    const server = installFakeAccountsServer({
      drivers: [
        driverPayload(),
        driverPayload({
          id: 3,
          name: 'Danilo Mendoza',
          verified: false,
          wallet_balance: -2500,
          rating_count: 0,
          online: false,
        }),
      ],
    })
    const wrapper = mount(DriversPage)
    await flushPromises()
    const { logs } = useAuditLogs()

    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).toContain('₱420.50')
    expect(wrapper.text()).toContain('6184-ND')
    expect(wrapper.text()).toContain('Danilo Mendoza')
    expect(wrapper.text()).toContain('Unverified')
    expect(wrapper.text()).toContain('No ratings')

    const suspendBtn = wrapper.findAll('button').find((b) => b.text().trim() === 'Suspend')
    await suspendBtn!.trigger('click')
    await wrapper.find('textarea').setValue('Failed vehicle check.')
    const confirmBtn = wrapper.findAll('button').find((b) => b.text().includes('Suspend Driver'))
    await confirmBtn!.trigger('click')
    await flushPromises()

    expect(server.accounts.drivers.get(32)?.suspension_reason).toBe('Failed vehicle check.')
    expect(wrapper.text()).toContain('Brandon Lee is suspended and signed out.')
    expect(wrapper.findAll('button').some((b) => b.text().trim() === 'Reactivate')).toBe(true)
    expect(logs.value[0]?.action).toBe('DRIVER_SUSPENDED')
  })

  it('shows a retry banner when drivers cannot load', async () => {
    const wrapper = mount(DriversPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Offline in tests.')
    expect(wrapper.text()).not.toContain('Brandon Lee')
  })
})
