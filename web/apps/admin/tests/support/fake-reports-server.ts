import { vi } from 'vitest'
import type { ReportKind } from '@/features/reports'

export function installFakeReportsServer(rowsByKind: Partial<Record<ReportKind, unknown[]>>) {
  const requests: string[] = []
  const fetchMock = vi.fn(async (input: RequestInfo | URL) => {
    const url = new URL(String(input), 'http://localhost')
    const path = url.pathname.replace(/^\/api/, '')
    requests.push(`${path}${url.search}`)
    const match = /^\/v1\/admin\/reports\/([a-z-]+)$/.exec(path)
    if (!match) {
      return new Response(JSON.stringify({ message: 'Offline in tests.' }), { status: 503 })
    }
    const kind = match[1] as ReportKind
    const range = url.searchParams.get('range') ?? 'last-30-days'
    return new Response(
      JSON.stringify({
        report: kind,
        range,
        from: '2026-11-17T00:00:00+08:00',
        to: '2026-12-17T00:00:00+08:00',
        timezone: 'Asia/Manila',
        rows: range === 'today' ? [] : (rowsByKind[kind] ?? []),
      }),
      { status: 200, headers: { 'Content-Type': 'application/json' } },
    )
  })
  vi.stubGlobal('fetch', fetchMock)
  return { fetchMock, requests }
}
