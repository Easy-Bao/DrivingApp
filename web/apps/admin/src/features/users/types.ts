export type ApplicationStatus = 'Pending Review' | 'Needs Re-upload' | 'Incomplete' | 'Approved'

export type ApplicationDocumentStatus = 'pending' | 'approved' | 'rejected'

export interface ApplicationDocument {
  id: number
  type: string
  docType: string
  status: ApplicationDocumentStatus
  contentType: string
  submittedAt: string
  rejectionReason: string
  expiresOn: string | null
  needsExpiry: boolean
}

export interface ApplicationDocumentSlot {
  type: string
  docType: string
  document: ApplicationDocument | null
}

export interface DriverApplication {
  id: string
  driverId: number
  ref: string
  applicant: string
  email: string
  phone: string
  vehicleType: string
  plate: string
  appliedAt: string
  accountStatus: string
  status: ApplicationStatus
  slots: ApplicationDocumentSlot[]
  approvedCount: number
}

export type DriverStatus = 'Active' | 'Low Balance (Locked)' | 'Suspended'

export interface DriverRecord {
  id: string
  name: string
  phone: string
  city: string
  vehicle: string
  todaZone: string
  trips: number
  rating: number
  walletBalanceCentavos: number
  status: DriverStatus
  suspensionReason?: string
}

export type RiderStanding = 'Good Standing' | 'VIP Rider' | 'Flagged (Dispute)' | 'Suspended'

export interface RiderRecord {
  id: string
  name: string
  phone: string
  barangay: string
  totalTrips: number
  lifetimeSpendCentavos: number
  rating: number
  standing: RiderStanding
  notes: string
}

export interface OperatorAccount {
  id: string
  name: string
  email: string
  role: string
  department: string
  mfaEnabled: boolean
  lastActive: string
  status: 'Active' | 'Suspended'
}

export interface RbacRole {
  id: string
  name: string
  usersCount: number
  summary: string
  scopes: string[]
}

export interface InviteOperatorInput {
  name: string
  email: string
  role: string
}

export interface SaveRoleInput {
  id?: string
  name: string
  description: string
  scopes: string[]
}

export type UserActionResult = { ok: true; message: string } | { ok: false; error: string }
