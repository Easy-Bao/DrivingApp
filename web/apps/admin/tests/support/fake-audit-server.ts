import { vi } from 'vitest'
import type { AuditEventPayload } from '@/features/audit'

export function auditPayload(overrides: Partial<AuditEventPayload> = {}): AuditEventPayload {
  return {
    id: 7,
    actor_id: 9,
    actor_name: 'Ops Admin',
    actor_role: 'admin',
    action: 'settlement.resolved',
    target_type: 'settlement',
    target_id: '16',
    outcome: 'success',
    created_at: '2026-12-16T02:00:00Z',
    ...overrides,
  }
}

export function installFakeAuditServer(events: AuditEventPayload[]) {
  const views: string[] = []
  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    if (path !== '/v1/admin/audit-events') {
      return new Response(JSON.stringify({ message: 'Offline in tests.' }), { status: 503 })
    }
    const view = url.searchParams.get('view') === 'all' ? 'all' : 'admins'
    views.push(view)
    const items = view === 'all' ? events : events.filter((event) => event.actor_role === 'admin')
    return new Response(JSON.stringify({ view, items, has_more: false }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    })
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, views }
}
