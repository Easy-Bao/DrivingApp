import { vi } from 'vitest'
import type { ApplicationDocumentPayload, DriverApplicationPayload } from '@/features/users'

const REQUIRED = ['driver_license', 'vehicle_registration', 'vehicle_photo', 'face_photo']

export function applicationDocument(
  id: number,
  type: string,
  status = 'pending',
  overrides: Partial<ApplicationDocumentPayload> = {},
): ApplicationDocumentPayload {
  return {
    id,
    document_type: type,
    status,
    content_type: 'image/png',
    submitted_at: '2026-12-14T02:00:00Z',
    rejection_reason: '',
    expires_on: null,
    ...overrides,
  }
}

export function applicationPayload(
  overrides: Partial<DriverApplicationPayload> = {},
): DriverApplicationPayload {
  return {
    driver_id: 32,
    name: 'Brandon Lee',
    email: 'brandon@example.test',
    phone: '+639171112233',
    vehicle_type: 'Tricycle',
    plate_number: '6184-ND',
    status: 'pending_review',
    account_status: 'active',
    applied_at: '2026-12-13T02:00:00Z',
    documents: [
      applicationDocument(1, 'driver_license'),
      applicationDocument(2, 'vehicle_registration'),
      applicationDocument(3, 'vehicle_photo'),
      applicationDocument(4, 'face_photo'),
    ],
    ...overrides,
  }
}

function deriveStatus(application: DriverApplicationPayload): DriverApplicationPayload['status'] {
  const byType = new Map(application.documents.map((item) => [item.document_type, item.status]))
  if (REQUIRED.some((type) => byType.get(type) === 'rejected')) return 'needs_reupload'
  if (REQUIRED.some((type) => !byType.has(type))) return 'incomplete'
  if (REQUIRED.every((type) => byType.get(type) === 'approved')) return 'approved'
  return 'pending_review'
}

export function installFakeApplicationServer(initial: DriverApplicationPayload[]) {
  const applications = new Map(initial.map((item) => [item.driver_id, structuredClone(item)]))
  const reviews: { id: number; body: Record<string, unknown> }[] = []
  const json = (body: unknown, status = 200) =>
    new Response(JSON.stringify(body), { status, headers: { 'Content-Type': 'application/json' } })

  const fetchMock = vi.fn(async (input: RequestInfo | URL, init?: RequestInit) => {
    const path = new URL(String(input), 'http://localhost').pathname.replace(/^\/api/, '')
    const method = (init?.method ?? 'GET').toUpperCase()
    if (method === 'GET' && path === '/v1/admin/driver-applications') {
      return json({ items: [...applications.values()], has_more: false })
    }
    const detail = /^\/v1\/admin\/driver-applications\/(\d+)$/.exec(path)
    if (method === 'GET' && detail) {
      const found = applications.get(Number(detail[1]))
      return found ? json(found) : json({ message: 'This driver application was not found.' }, 404)
    }
    const review = /^\/v1\/admin\/documents\/(\d+)\/review$/.exec(path)
    if (method === 'PATCH' && review) {
      const body = JSON.parse(String(init?.body)) as Record<string, string>
      reviews.push({ id: Number(review[1]), body })
      for (const application of applications.values()) {
        const document = application.documents.find((item) => item.id === Number(review[1]))
        if (!document) continue
        document.status = body.status!
        document.rejection_reason = body.reason ?? ''
        document.expires_on = body.expires_on ?? null
        application.status = deriveStatus(application)
        return json(document)
      }
      return json({ message: 'document not found' }, 404)
    }
    if (path.endsWith('/content')) {
      return new Response(new Blob(['bytes'], { type: 'image/png' }), { status: 200 })
    }
    return json({ message: 'Offline in tests.' }, 503)
  })
  vi.stubGlobal('fetch', fetchMock)
  return { applications, reviews, fetchMock }
}
