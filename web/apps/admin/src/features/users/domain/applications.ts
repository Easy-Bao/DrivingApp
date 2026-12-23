import { documentLabel } from '@/features/documents'
import type {
  ApplicationDocumentPayload,
  DriverApplicationPayload,
} from '@/features/users/data/applications-api'
import type {
  ApplicationDocument,
  ApplicationDocumentStatus,
  ApplicationStatus,
  DriverApplication,
} from '@/features/users/types'

export const REQUIRED_APPLICATION_DOCUMENTS = [
  'driver_license',
  'vehicle_registration',
  'vehicle_photo',
  'face_photo',
] as const

const STATUS_LABELS: Record<DriverApplicationPayload['status'], ApplicationStatus> = {
  incomplete: 'Incomplete',
  pending_review: 'Pending Review',
  needs_reupload: 'Needs Re-upload',
  approved: 'Approved',
}

const DATED = new Set(['driver_license', 'vehicle_registration'])

function toApplicationDocument(payload: ApplicationDocumentPayload): ApplicationDocument {
  const status: ApplicationDocumentStatus =
    payload.status === 'approved' || payload.status === 'rejected' ? payload.status : 'pending'
  return {
    id: payload.id,
    type: payload.document_type,
    docType: documentLabel(payload.document_type),
    status,
    contentType: payload.content_type,
    submittedAt: payload.submitted_at,
    rejectionReason: payload.rejection_reason,
    expiresOn: payload.expires_on,
    needsExpiry: DATED.has(payload.document_type),
  }
}

export function toDriverApplication(payload: DriverApplicationPayload): DriverApplication {
  const documents = payload.documents.map(toApplicationDocument)
  const slots = REQUIRED_APPLICATION_DOCUMENTS.map((type) => ({
    type,
    docType: documentLabel(type),
    document: documents.find((document) => document.type === type) ?? null,
  }))
  return {
    id: String(payload.driver_id),
    driverId: payload.driver_id,
    ref: `DRV-${payload.driver_id}`,
    applicant: payload.name || payload.email,
    email: payload.email,
    phone: payload.phone,
    vehicleType: payload.vehicle_type,
    plate: payload.plate_number,
    appliedAt: payload.applied_at,
    accountStatus: payload.account_status,
    status: STATUS_LABELS[payload.status] ?? 'Incomplete',
    slots,
    approvedCount: slots.filter((slot) => slot.document?.status === 'approved').length,
  }
}

export function pendingDocuments(application: DriverApplication): ApplicationDocument[] {
  return application.slots
    .map((slot) => slot.document)
    .filter((document): document is ApplicationDocument => document?.status === 'pending')
}
