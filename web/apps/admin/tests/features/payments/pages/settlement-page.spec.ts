import { beforeEach, describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import SettlementDetailPage from '@/features/payments/pages/SettlementPage.vue'
import { installFakePaymentsServer, settlementPayload } from '../../../support/fake-payments-server'

let routeId = '16'

vi.mock('vue-router', () => ({
  useRoute: () => ({ params: { id: routeId } }),
  useRouter: () => ({ back: vi.fn(), push: vi.fn() }),
}))

function findButton(wrapper: ReturnType<typeof mount>, label: string) {
  return wrapper.findAll('button').find((button) => button.text() === label)
}

describe('payments/settlements/[id] page', () => {
  beforeEach(() => {
    routeId = '16'
  })

  it('waives an unconfirmed fare with a note and shows the decision', async () => {
    const server = installFakePaymentsServer({ settlements: [settlementPayload()] })
    const wrapper = mount(SettlementDetailPage, { attachTo: document.body })
    await flushPromises()

    expect(wrapper.text()).toContain('Settlement STL-16')
    expect(wrapper.text()).toContain('Needs Review')
    expect(wrapper.text()).toContain('₱30.00')

    await findButton(wrapper, 'Waive Unpaid Fare')!.trigger('click')
    const note = document.body.querySelector('textarea') as HTMLTextAreaElement
    note.value = 'Rider paid less after a detour.'
    note.dispatchEvent(new Event('input'))
    await flushPromises()
    const confirm = Array.from(document.body.querySelectorAll('button')).find(
      (button) => button.textContent?.trim() === 'Waive',
    ) as HTMLButtonElement
    confirm.click()
    await flushPromises()

    expect(server.requests.find((request) => request.method === 'POST')).toMatchObject({
      path: '/v1/admin/settlements/16/resolve',
      body: { resolution: 'waived', note: 'Rider paid less after a detour.' },
    })
    expect(wrapper.text()).toContain('Unpaid fare waived.')
    expect(wrapper.text()).toContain('Rider paid less after a detour.')
    expect(findButton(wrapper, 'Waive Unpaid Fare')).toBeUndefined()
    expect(findButton(wrapper, 'Mark as Paid')).toBeDefined()
    wrapper.unmount()
  })

  it('has no actions for a paid settlement', async () => {
    installFakePaymentsServer({
      settlements: [settlementPayload({ cash_outcome: 'paid', payment_status: 'paid' })],
    })
    const wrapper = mount(SettlementDetailPage)
    await flushPromises()
    expect(wrapper.text()).toContain('The driver confirmed full cash payment.')
    expect(findButton(wrapper, 'Mark as Paid')).toBeUndefined()
  })

  it('shows not found for an unknown or invalid settlement', async () => {
    installFakePaymentsServer({ settlements: [] })
    const wrapper = mount(SettlementDetailPage)
    await flushPromises()
    expect(wrapper.text()).toContain('Settlement Not Found')

    routeId = '../../etc'
    const invalid = mount(SettlementDetailPage)
    await flushPromises()
    expect(invalid.text()).toContain('Settlement Not Found')
  })

  it('keeps the back button available when loading the settlement fails', async () => {
    const wrapper = mount(SettlementDetailPage)
    await flushPromises()

    expect(wrapper.find('[role="alert"]').text()).toContain('Offline in tests.')
    expect(findButton(wrapper, 'Back')).toBeDefined()
  })
})
