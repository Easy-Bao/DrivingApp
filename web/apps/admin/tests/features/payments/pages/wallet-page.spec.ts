import { describe, expect, it } from 'vitest'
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
    expect(wrapper.findAll('tbody tr')).toHaveLength(1)
  })
})
