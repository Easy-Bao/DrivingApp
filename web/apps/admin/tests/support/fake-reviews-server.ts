import { vi } from 'vitest'
import type { ReviewPayload } from '@/features/support'

export function reviewPayload(overrides: Partial<ReviewPayload> = {}): ReviewPayload {
  return {
    kind: 'rider',
    id: 5,
    ride_id: 41,
    reference: '7016-0041',
    author_id: 4,
    author_name: 'Althea Villanueva',
    subject_id: 3,
    subject_name: 'Brandon Lee',
    rating: 1,
    comment: 'Driver shouted at me.',
    created_at: '2026-12-14T09:20:00Z',
    hidden: false,
    hidden_reason: '',
    hidden_at: null,
    hidden_by_name: '',
    ...overrides,
  }
}

export function installFakeReviewsServer(initial: ReviewPayload[] = []) {
  const reviews = structuredClone(initial)
  const requests: { method: string; path: string; body: Record<string, string> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(input), 'http://localhost').pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    const body = init?.body ? (JSON.parse(String(init.body)) as Record<string, string>) : {}
    requests.push({ method, path, body })
    if (method === 'GET' && path === '/v1/admin/reviews') {
      return json({ items: reviews, has_more: false })
    }
    const action = /^\/v1\/admin\/reviews\/(\d+)\/(hide|restore)$/.exec(path)
    if (method === 'POST' && action) {
      const found = reviews.find((item) => item.kind === 'rider' && item.id === Number(action[1]))
      if (!found) return json({ message: 'This review was not found.' }, 404)
      if (action[2] === 'hide') {
        found.hidden = true
        found.hidden_reason = (body.reason ?? '').trim()
        found.hidden_by_name = 'Ops Admin'
      } else {
        found.hidden = false
        found.hidden_reason = ''
        found.hidden_by_name = ''
      }
      return new Response(null, { status: 204 })
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, reviews, requests }
}
