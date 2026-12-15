import { vi } from 'vitest'
import type { DriverDocumentPayload } from '@/features/documents'

export function documentPayload(overrides: Partial<DriverDocumentPayload>): DriverDocumentPayload {
  return {
    id: 1,
    driver_id: 32,
    driver_name: 'Rodelio Cruz',
    driver_email: 'rodelio@example.test',
    driver_phone: '+639170000001',
    vehicle_type: 'Tricycle',
    plate_number: 'ABC 123',
    document_type: 'driver_license',
    status: 'pending',
    content_type: 'image/png',
    size_bytes: 2048,
    submitted_at: '2026-12-14T02:00:00Z',
    reviewed_at: null,
    reviewer_name: '',
    rejection_reason: '',
    expires_on: null,
    expiry_reminder_sent_at: null,
    replaced: false,
    ...overrides,
  }
}

export interface FakeDocumentCall {
  method: string
  path: string
  body: unknown
}

export function installFakeDocumentServer(initial: DriverDocumentPayload[]) {
  const documents = new Map(initial.map((document) => [document.id, { ...document }]))
  const calls: FakeDocumentCall[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const url = new URL(String(input), 'http://localhost')
    const method = (init?.method ?? 'GET').toUpperCase()
    const body = typeof init?.body === 'string' ? JSON.parse(init.body) : undefined
    const path = url.pathname.replace(/^\/api/, '')
    calls.push({ method, path, body })

    if (method === 'GET' && path === '/v1/admin/documents/queue') {
      const view = url.searchParams.get('view')
      const items = [...documents.values()].filter((document) => {
        if (view === 'pending') return document.status === 'pending'
        if (view === 'rejected') return document.status === 'rejected'
        return document.status === 'approved' && document.expires_on !== null
      })
      return json({ view, items, has_more: false })
    }
    const match = /^\/v1\/admin\/documents\/(\d+)\/(review|reopen|expiry-reminder|content)$/.exec(
      path,
    )
    const document = match ? documents.get(Number(match[1])) : undefined
    if (match && !document) return json({ message: 'document not found' }, 404)
    if (match && document) {
      const action = match[2]
      if (action === 'content') {
        return new Response(new Blob(['image-bytes'], { type: document.content_type }), {
          status: 200,
        })
      }
      if (action === 'review') {
        if (body.status === 'rejected' && !String(body.reason ?? '').trim()) {
          return json({ message: 'Add a reason for the rejection.' }, 422)
        }
        document.status = body.status
        document.rejection_reason = body.reason ?? ''
        document.expires_on = body.expires_on ?? null
        document.reviewed_at = '2026-12-15T02:00:00Z'
        document.reviewer_name = 'Ops Admin'
        return json(document)
      }
      if (action === 'reopen') {
        if (document.replaced) {
          return json({ message: 'Only the latest rejected upload can be reopened.' }, 409)
        }
        document.status = 'pending'
        document.rejection_reason = ''
        return json(document)
      }
      document.expiry_reminder_sent_at = new Date().toISOString()
      return json(document)
    }
    if (method === 'POST' && path === '/v1/admin/documents/expiry-reminders') {
      let reminded = 0
      for (const item of documents.values()) {
        if (item.status === 'approved' && item.expires_on && !item.expiry_reminder_sent_at) {
          item.expiry_reminder_sent_at = new Date().toISOString()
          reminded += 1
        }
      }
      return json({ reminded })
    }
    return json({ message: 'not found' }, 404)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { documents, calls, fetchMock }
}
