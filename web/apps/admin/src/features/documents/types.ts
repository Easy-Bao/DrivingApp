export type DocumentView = 'pending' | 'rejected' | 'expiring'

export type ExpiryStatus = 'Expired' | 'Expiring Soon' | 'Reminder Sent'

export interface DriverDocumentRecord {
  id: number
  ref: string
  driverId: number
  driver: string
  driverEmail: string
  driverPhone: string
  vehicle: string
  type: string
  docType: string
  contentType: string
  submittedAt: string
  reviewedAt: string | null
  reviewerName: string
  rejectionReason: string
  expiresOn: string | null
  remindedAt: string | null
  replaced: boolean
  needsExpiry: boolean
}

export interface ExpiringDocumentRecord extends DriverDocumentRecord {
  expiresOn: string
  daysLeft: number
  status: ExpiryStatus
  canRemind: boolean
}

export interface VerificationChecklist {
  clearScan: boolean
  nameMatches: boolean
  notEdited: boolean
}

export type DocumentActionResult =
  | { ok: true; message: string; count?: number }
  | { ok: false; error: string }

export interface DocumentPreviewInput {
  docId: string
  title: string
  holder: string
  authority: string
  plateOrRef: string
  side?: 'Front' | 'Back'
  subtitle?: string
}
