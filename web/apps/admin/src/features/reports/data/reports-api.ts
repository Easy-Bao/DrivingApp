import { httpClient } from '@/core/http/http-client'
import type { ReportKind, ReportPayload, ReportRange } from '@/features/reports/types'

export function fetchReport<Row>(
  kind: ReportKind,
  range: ReportRange,
): Promise<ReportPayload<Row>> {
  return httpClient<ReportPayload<Row>>(
    `/v1/admin/reports/${kind}?range=${encodeURIComponent(range)}`,
  )
}
