import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import WalletPage from '@/features/payments/pages/WalletPage.vue'
import {
  driverEarningsPayload,
  installFakePaymentsServer,
} from '../../../support/fake-payments-server'

describe('payments/wallet page', () => {
  it('lists live wallet balances, highest first', async () => {
    installFakePaymentsServer({
      earnings: [
        driverEarningsPayload({
          driver_id: 32,
          name: 'Nora Santos',
          balance: 0,
          balance_updated_at: null,
        }),
        driverEarningsPayload({ account_status: 'suspended' }),
      ],
    })
    const wrapper = mount(WalletPage, { global: { stubs: { RouterLink: true } } })
    await flushPromises()

    const rows = wrapper.findAll('tbody tr')
    expect(rows[0]!.text()).toContain('Brandon Lee')
    expect(rows[0]!.text()).toContain('₱145.96')
    expect(rows[0]!.text()).toContain('Suspended')
    expect(rows[1]!.text()).toContain('Never')
    expect(wrapper.text()).toContain('1 / 2')

    await wrapper.find('input[aria-label="Search driver wallets"]').setValue('nora')
    await vi.waitFor(() => expect(wrapper.findAll('tbody tr')).toHaveLength(1))
    expect(wrapper.text()).toContain('Balance in Results')
  })

  it('only calls the balance a total once every driver is loaded', async () => {
    installFakePaymentsServer({
      pageSize: 1,
      earnings: [
        driverEarningsPayload(),
        driverEarningsPayload({ driver_id: 32, name: 'Nora Santos', balance: 10000 }),
      ],
    })
    const wrapper = mount(WalletPage, { global: { stubs: { RouterLink: true } } })
    await flushPromises()
    expect(wrapper.text()).toContain('Balance Shown')
    expect(wrapper.text()).not.toContain('Total Balance')

    await wrapper
      .findAll('button')
      .find((button) => button.text() === 'Load more')!
      .trigger('click')
    await flushPromises()
    expect(wrapper.text()).toContain('Total Balance')
    expect(wrapper.text()).toContain('₱245.96')
  })
})
