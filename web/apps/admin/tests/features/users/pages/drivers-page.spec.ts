import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import DriversPage from '@/features/users/pages/DriversPage.vue'
import { driverPayload, installFakeAccountsServer } from '../../../support/fake-accounts-server'

describe('users/drivers page', () => {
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

    const inspectBtn = wrapper.findAll('button').find((b) => b.text().trim() === 'Inspect')
    await inspectBtn!.trigger('click')
    const historyLink = wrapper.findAll('a').find((a) => a.text().trim() === 'Top-up History')
    expect(historyLink?.attributes('href')).toBe('/payments/top-up-history?q=%2B639171112233')
    const applicationLink = wrapper.findAll('a').find((a) => a.text().trim() === 'View Application')
    expect(applicationLink?.attributes('href')).toBe('/users/driver-applications/32')
    expect(wrapper.find('#driver-credits-heading').text()).toBe('Credits')
  })

  it('shows a retry banner when drivers cannot load', async () => {
    const wrapper = mount(DriversPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Offline in tests.')
    expect(wrapper.text()).not.toContain('Brandon Lee')
  })

  it('loads older drivers on request and keeps them current after a suspension', async () => {
    const server = installFakeAccountsServer(
      {
        drivers: [
          driverPayload(),
          driverPayload({ id: 3, name: 'Danilo Mendoza', plate_number: 'ZZZ-111' }),
        ],
      },
      1,
    )
    const wrapper = mount(DriversPage)
    await flushPromises()

    expect(wrapper.text()).toContain('Brandon Lee')
    expect(wrapper.text()).not.toContain('Danilo Mendoza')
    expect(wrapper.text()).toContain('Showing 1 drivers. Older ones are available.')

    await wrapper
      .findAll('button')
      .find((b) => b.text() === 'Load more')!
      .trigger('click')
    await flushPromises()
    expect(server.requests[server.requests.length - 1]).toMatchObject({
      kind: 'drivers',
      cursor: '32',
    })
    expect(wrapper.text()).toContain('Danilo Mendoza')
    expect(wrapper.findAll('button').some((b) => b.text() === 'Load more')).toBe(false)

    const suspendButtons = wrapper.findAll('button').filter((b) => b.text().trim() === 'Suspend')
    await suspendButtons[1]!.trigger('click')
    await wrapper.find('textarea').setValue('Expired papers.')
    await wrapper
      .findAll('button')
      .find((b) => b.text().includes('Suspend Driver'))!
      .trigger('click')
    await flushPromises()

    expect(server.accounts.drivers.get(3)?.account_status).toBe('suspended')
    expect(wrapper.text()).toContain('Danilo Mendoza')
    expect(wrapper.findAll('button').some((b) => b.text().trim() === 'Reactivate')).toBe(true)
  })
})
