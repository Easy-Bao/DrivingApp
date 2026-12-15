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

export type DriverStatus = 'Active' | 'Unverified' | 'Suspended'

export interface DriverRecord {
  id: string
  driverId: number
  name: string
  email: string
  phone: string
  vehicle: string
  plate: string
  trips: number
  rating: number
  ratingCount: number
  walletBalanceCentavos: number
  online: boolean
  verified: boolean
  status: DriverStatus
  suspensionReason: string
  suspendedAt: string | null
  joinedAt: string
}

export type RiderStanding = 'Active' | 'Suspended'

export interface RiderRecord {
  id: string
  riderId: number
  name: string
  email: string
  phone: string
  totalTrips: number
  cancelledTrips: number
  lifetimeSpendCentavos: number
  rating: number
  ratingCount: number
  standing: RiderStanding
  suspensionReason: string
  suspendedAt: string | null
  joinedAt: string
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
