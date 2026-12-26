import type { DriverDocumentPayload } from '@/features/documents/data/documents-api'
import type {
  DriverDocumentRecord,
  ExpiringDocumentRecord,
  ExpiryStatus,
} from '@/features/documents/types'
import { getDaysUntilIsoDate } from '@/shared'

export const REMINDER_COOLDOWN_DAYS = 7

export const REJECTION_GROUNDS = [
  'Photo is blurry or hard to read',
  'Name does not match the driver',
  'Document has expired',
  'Wrong document uploaded',
  'Plate number does not match the vehicle',
  'Face is not clearly visible',
  'Vehicle is not fully visible',
]

const GROUNDS_BY_TYPE: Record<string, readonly string[]> = {
  driver_license: [
    'Photo is blurry or hard to read',
    'Name does not match the driver',
    'Document has expired',
    'Wrong document uploaded',
  ],
  vehicle_registration: [
    'Photo is blurry or hard to read',
    'Plate number does not match the vehicle',
    'Document has expired',
    'Wrong document uploaded',
  ],
  vehicle_photo: [
    'Vehicle is not fully visible',
    'Plate number does not match the vehicle',
    'Photo is blurry or hard to read',
    'Wrong document uploaded',
  ],
  face_photo: [
    'Face is not clearly visible',
    'Photo is blurry or hard to read',
    'Wrong document uploaded',
  ],
}

export function rejectionGroundsFor(type: string): readonly string[] {
  return GROUNDS_BY_TYPE[type] ?? REJECTION_GROUNDS
}

const DOCUMENT_LABELS: Record<string, string> = {
  driver_license: 'Driver license',
  vehicle_registration: 'Vehicle papers (OR/CR)',
  vehicle_photo: 'Vehicle photo',
  face_photo: 'Face photo',
}

const DATED_DOCUMENTS = new Set(['driver_license', 'vehicle_registration'])

export function documentLabel(type: string): string {
  return DOCUMENT_LABELS[type] ?? type.replace(/_/g, ' ')
}

export function toDocumentRecord(payload: DriverDocumentPayload): DriverDocumentRecord {
  const vehicle =
    payload.vehicle_type && payload.plate_number
      ? `${payload.vehicle_type} (${payload.plate_number})`
      : payload.vehicle_type || payload.plate_number || ''
  return {
    id: payload.id,
    ref: `DOC-${payload.id}`,
    driverId: payload.driver_id,
    driver: payload.driver_name || payload.driver_email || `Driver ${payload.driver_id}`,
    driverEmail: payload.driver_email,
    driverPhone: payload.driver_phone,
    vehicle,
    type: payload.document_type,
    docType: documentLabel(payload.document_type),
    contentType: payload.content_type,
    submittedAt: payload.submitted_at,
    reviewedAt: payload.reviewed_at,
    reviewerName: payload.reviewer_name,
    rejectionReason: payload.rejection_reason,
    expiresOn: payload.expires_on,
    remindedAt: payload.expiry_reminder_sent_at,
    replaced: payload.replaced,
    needsExpiry: DATED_DOCUMENTS.has(payload.document_type),
  }
}

export function toExpiringRecord(
  record: DriverDocumentRecord,
  now = new Date(),
): ExpiringDocumentRecord | null {
  if (!record.expiresOn) return null
  const daysLeft = getDaysUntilIsoDate(record.expiresOn, now)
  if (daysLeft === null) return null
  const remindedRecently =
    record.remindedAt !== null &&
    now.getTime() - new Date(record.remindedAt).getTime() < REMINDER_COOLDOWN_DAYS * 86_400_000
  let status: ExpiryStatus = 'Expiring Soon'
  if (daysLeft < 0) status = 'Expired'
  else if (remindedRecently) status = 'Reminder Sent'
  return {
    ...record,
    expiresOn: record.expiresOn,
    daysLeft,
    status,
    canRemind: !remindedRecently,
    remindedRecently,
  }
}
