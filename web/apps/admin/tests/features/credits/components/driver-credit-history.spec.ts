import { describe, expect, it, vi } from 'vitest'
import { flushPromises, mount } from '@vue/test-utils'
import { DriverCreditHistory } from '@/features/credits'
import type { CreditEntryPayload } from '@/features/credits/data/credits-api'

function entry(id: number, overrides: Partial<CreditEntryPayload> = {}): CreditEntryPayload {
  return {
    id,
    kind: 'booking_fee',
    amount: -5,
    balance_after: 100 - (10 - id) * 5,
    booking_reference: `70${id}`,
    created_at: '2026-12-16T03:00:00Z',
    ...overrides,
  }
}

function installFakeDriverCredits(options: {
  balance: number | (() => number)
  entries: CreditEntryPayload[]
  failEntries?: boolean
}) {
  const paths: string[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
  vi.stubGlobal(
    'fetch',
    vi.fn(async (input: RequestInfo | URL) => {
      const url = new URL(String(input), window.location.origin)
      const path = url.pathname.replace(/^\/api/, '')
      paths.push(path + url.search)
      if (path === '/v1/admin/credits/drivers/32') {
        const balance = typeof options.balance === 'function' ? options.balance() : options.balance
        return json({ balance, booking_fee: 5, can_take_bookings: balance >= 5 })
      }
      if (path === '/v1/admin/credits/drivers/32/entries') {
        if (options.failEntries)
          return json({ message: 'Credits are unavailable right now. Try again.' }, 503)
        const before = Number(url.searchParams.get('before') ?? Infinity)
        const older = options.entries.filter((item) => item.id < before)
        const items = older.slice(0, 2)
        return json({ items, next_before: older.length > 2 ? items[1]!.id : null })
      }
      return json({ message: 'Offline in tests.' }, 503)
    }),
  )
  return { paths }
}

describe('credits/driver credit history', () => {
  it('shows the balance and pages through older entries', async () => {
    const server = installFakeDriverCredits({
      balance: 95,
      entries: [
        entry(9),
        entry(8),
        entry(7, {
          kind: 'top_up',
          amount: 200,
          top_up_reference: 'TU-ABCD2345',
          booking_reference: undefined,
        }),
      ],
    })
    const wrapper = mount(DriverCreditHistory, { props: { driverId: 32 } })
    await flushPromises()

    expect(wrapper.text()).toContain('95 credits')
    expect(wrapper.text()).toContain('Can take bookings')
    expect(wrapper.findAll('li')).toHaveLength(2)
    expect(wrapper.text()).toContain('Trip 709')
    expect(wrapper.text()).toContain('−5')

    const loadOlder = wrapper.findAll('button').find((button) => /load more/i.test(button.text()))
    await loadOlder!.trigger('click')
    await flushPromises()

    expect(server.paths).toContain('/v1/admin/credits/drivers/32/entries?before=8')
    expect(wrapper.findAll('li')).toHaveLength(3)
    expect(wrapper.text()).toContain('TU-ABCD2345')
    expect(wrapper.text()).toContain('+200')
    expect(wrapper.findAll('button').some((button) => /load more/i.test(button.text()))).toBe(false)
  })

  it('says when the driver cannot take bookings and has no history', async () => {
    installFakeDriverCredits({ balance: 0, entries: [] })
    const wrapper = mount(DriverCreditHistory, { props: { driverId: 32 } })
    await flushPromises()

    expect(wrapper.text()).toContain('Too low to take bookings')
    expect(wrapper.text()).toContain('No credit activity yet.')
  })

  it('shows a retry banner when credits cannot load', async () => {
    installFakeDriverCredits({ balance: 85, entries: [], failEntries: true })
    const wrapper = mount(DriverCreditHistory, { props: { driverId: 32 } })
    await flushPromises()

    expect(wrapper.text()).toContain('Credits are unavailable right now. Try again.')
    expect(wrapper.text()).not.toContain('No credit activity yet.')
  })

  it('reloads once when a charge lands between the balance and the history', async () => {
    let summaryCalls = 0
    const server = installFakeDriverCredits({
      balance: () => (++summaryCalls === 1 ? 5 : 0),
      entries: [entry(9, { balance_after: 0 })],
    })
    const wrapper = mount(DriverCreditHistory, { props: { driverId: 32 } })
    await flushPromises()

    expect(server.paths.filter((path) => path === '/v1/admin/credits/drivers/32')).toHaveLength(2)
    expect(wrapper.text()).toContain('Too low to take bookings')
    expect(wrapper.text()).not.toContain('Can take bookings')
  })

  it('asks for a retry when the balance and history keep disagreeing', async () => {
    installFakeDriverCredits({ balance: 5, entries: [entry(9, { balance_after: 0 })] })
    const wrapper = mount(DriverCreditHistory, { props: { driverId: 32 } })
    await flushPromises()

    expect(wrapper.text()).not.toContain('Can take bookings')
    expect(wrapper.find('[role="alert"]').exists()).toBe(true)
  })
})
