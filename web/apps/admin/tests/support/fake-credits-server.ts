import { vi } from 'vitest'
import type { PaymentDetailsPayload, TopUpPayload } from '@/features/credits'

export function topUpPayload(overrides: Partial<TopUpPayload> = {}): TopUpPayload {
  return {
    id: 5,
    reference: 'TU-ABCD2345',
    amount: 200,
    price_amount: 16_800,
    commission_amount: 2_800,
    payment_method: 'bank_qr',
    payer_reference: 'BDO-778',
    status: 'pending',
    rejection_reason: '',
    reviewed_at: null,
    created_at: '2026-12-16T02:00:00Z',
    driver: { id: 41, name: 'Rodelio Cruz', phone: '+639171234567', balance: 3 },
    reviewer_name: '',
    ...overrides,
  }
}

export function paymentDetailsPayload(
  overrides: Partial<PaymentDetailsPayload> = {},
): PaymentDetailsPayload {
  return {
    bank_name: 'BDO',
    account_name: 'Drive Ops',
    account_number: '0012 3456',
    updated_at: '2026-12-16T01:00:00Z',
    updated_by_name: 'Finance',
    ...overrides,
  }
}

interface Call {
  method: string
  path: string
  search: URLSearchParams
  body: unknown
}

export function installFakeCreditsServer(
  topUps: TopUpPayload[] = [topUpPayload()],
  details: PaymentDetailsPayload | null = paymentDetailsPayload(),
) {
  const state = { topUps: new Map(topUps.map((topUp) => [topUp.id, topUp])), details }
  const calls: Call[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })
  const image = () => new Response(new Blob(['png'], { type: 'image/png' }), { status: 200 })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    const body =
      init?.body instanceof FormData
        ? Object.fromEntries(init.body.entries())
        : init?.body
          ? JSON.parse(String(init.body))
          : undefined
    calls.push({ method, path, search: url.searchParams, body })

    if (path === '/v1/admin/credits/top-ups' && method === 'GET') {
      const status = url.searchParams.get('status') ?? 'pending'
      const search = (url.searchParams.get('q') ?? '').trim().toLowerCase()
      const items = [...state.topUps.values()].filter((topUp) => {
        if (status !== 'all' && topUp.status !== status) return false
        if (!search) return true
        return [topUp.reference, topUp.payer_reference, topUp.driver.name, topUp.driver.phone].some(
          (field) => field.toLowerCase().includes(search),
        )
      })
      return json({ items, has_more: false, next_cursor: '' })
    }
    const review = path.match(/^\/v1\/admin\/credits\/top-ups\/(\d+)\/(approve|reject|proof)$/)
    if (review) {
      const topUp = state.topUps.get(Number(review[1]))
      if (!topUp) return json({ message: 'This top up was not found.' }, 404)
      if (review[2] === 'proof') return image()
      if (topUp.status !== 'pending') {
        return json({ message: 'This top up was already reviewed.' }, 409)
      }
      const approved = review[2] === 'approve'
      const updated: TopUpPayload = {
        ...topUp,
        status: approved ? 'approved' : 'rejected',
        rejection_reason: approved ? '' : String((body as { reason: string }).reason),
        reviewed_at: '2026-12-16T03:00:00Z',
        reviewer_name: 'Ops Admin',
        driver: {
          ...topUp.driver,
          balance: topUp.driver.balance + (approved ? topUp.amount : 0),
        },
      }
      state.topUps.set(topUp.id, updated)
      return json(updated)
    }
    if (path === '/v1/admin/credits/payment-details') {
      if (method === 'PUT') {
        const form = body as Record<string, FormDataEntryValue>
        if (!state.details && !form.qr_code) {
          return json({ message: 'Add the payment QR code.' }, 422)
        }
        state.details = paymentDetailsPayload({
          bank_name: String(form.bank_name),
          account_name: String(form.account_name),
          account_number: String(form.account_number),
          updated_by_name: 'Ops Admin',
        })
        return json(state.details)
      }
      return state.details
        ? json(state.details)
        : json({ message: 'Top ups are not available yet.' }, 404)
    }
    if (path === '/v1/admin/credits/payment-details/qr') {
      return state.details ? image() : json({ message: 'Top ups are not available yet.' }, 404)
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, calls, state }
}
