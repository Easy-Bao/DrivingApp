import type { ReportRange } from '@/features/reports/types'

export const REPORT_RANGE_LABELS: Record<ReportRange, string> = {
  today: 'Today',
  'last-7-days': 'Last 7 Days',
  'last-30-days': 'Last 30 Days',
  'this-quarter': 'This Quarter',
}

export const RESPONSIBILITY_REPORT_LABELS: Record<string, string> = {
  passenger_fault: 'Rider',
  driver_fault: 'Driver',
  system_fault: 'System',
  no_fault: 'No Fault',
  safety_related: 'Safety',
  admin_override: 'Admin',
  pending_review: 'Not Reviewed',
}

export const CANCELLED_BY_LABELS: Record<string, string> = {
  rider: 'Rider',
  driver: 'Driver',
  system: 'System',
  admin: 'Admin',
}

export const DOCUMENT_TYPE_LABELS: Record<string, string> = {
  driver_license: 'Driver License',
  vehicle_registration: 'Vehicle Registration',
  vehicle_insurance: 'Insurance',
  government_id: 'Government ID',
  vehicle_photo: 'Vehicle Photo',
  face_photo: 'Face Photo',
}

export function humanizeKey(value: string): string {
  const spaced = value.replace(/[_-]+/g, ' ').trim()
  return spaced ? spaced.charAt(0).toUpperCase() + spaced.slice(1) : ''
}

function parseDay(value: string): Date | null {
  const match = /^(\d{4})-(\d{2})-(\d{2})$/.exec(value)
  if (!match) return null
  return new Date(Number(match[1]), Number(match[2]) - 1, Number(match[3]))
}

export function formatReportDay(value: string): string {
  const date = parseDay(value)
  if (!date) return value
  return date.toLocaleDateString([], { weekday: 'short', month: 'short', day: 'numeric' })
}

export function formatReportMonth(value: string): string {
  const date = parseDay(value)
  if (!date) return value
  return date.toLocaleDateString([], { month: 'long', year: 'numeric' })
}

export function formatHourWindow(hour: number): string {
  const label = (value: number) => {
    const normalized = ((value % 24) + 24) % 24
    const suffix = normalized < 12 ? 'AM' : 'PM'
    const twelve = normalized % 12 === 0 ? 12 : normalized % 12
    return `${twelve} ${suffix}`
  }
  return `${label(hour)} – ${label(hour + 1)}`
}

export function percent(part: number, whole: number): string {
  if (whole <= 0) return '—'
  return `${Math.round((part / whole) * 100)}%`
}
