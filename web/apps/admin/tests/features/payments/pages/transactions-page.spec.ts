import { describe, expect, it } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import TransactionsPage from '@/features/payments/pages/TransactionsPage.vue'
import {
  installFakePaymentsServer,
  walletLedgerPayload,
} from '../../../support/fake-payments-server'
import { waitForSearch } from '../../../support/wait-for-search'

describe('payments/transactions page', () => {
  it('lists live wallet entries with totals and search', async () => {
    installFakePaymentsServer({
      ledger: [
        walletLedgerPayload(),
        walletLedgerPayload({
          id: 7,
          driver_id: 9,
          driver_name: 'Ramon Diaz',
          reference: '7016-0050',
          amount: 1000,
          commission_amount: 200,
        }),
      ],
    })
    const wrapper = mount(TransactionsPage)
    await flushPromises()

    expect(wrapper.text()).toContain('LED-6')
    expect(wrapper.text()).toContain('Cash Trip')
    expect(wrapper.text()).toContain('+₱23.44')
    expect(wrapper.text()).toContain('₱4.13')
    expect(wrapper.text()).toContain('+₱10.00')
    expect(wrapper.text()).toContain('₱2.00')

    await wrapper.find('input[aria-label="Search wallet ledger"]').setValue('ramon')
    await waitForSearch()
    expect(wrapper.text()).toContain('LED-7')
    expect(wrapper.text()).not.toContain('LED-6')
  })

  it('explains an empty ledger', async () => {
    installFakePaymentsServer({ ledger: [] })
    const wrapper = mount(TransactionsPage)
    await flushPromises()
    expect(wrapper.text()).toContain('No wallet entries yet')
  })

  it('formats negative wallet adjustments without a double sign', async () => {
    installFakePaymentsServer({
      ledger: [walletLedgerPayload({ id: 9, amount: -500, commission_amount: 0 })],
    })
    const wrapper = mount(TransactionsPage)
    await flushPromises()

    expect(wrapper.text()).not.toContain('+-')
    expect(wrapper.text()).toContain('-₱5.00')
  })
})
