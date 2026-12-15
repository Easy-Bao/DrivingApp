import { resetStaffForTesting } from '@/features/users/composables/use-staff'

export {
  APPLICATIONS_REFRESH_MS,
  useDriverApplication,
  useDriverApplications,
} from '@/features/users/composables/use-driver-applications'
export {
  REQUIRED_APPLICATION_DOCUMENTS,
  pendingDocuments,
  toDriverApplication,
} from '@/features/users/domain/applications'
export type {
  ApplicationDocumentPayload,
  DriverApplicationListPayload,
  DriverApplicationPayload,
} from '@/features/users/data/applications-api'
export { ACCOUNTS_REFRESH_MS, useDrivers } from '@/features/users/composables/use-drivers'
export { toDriverRecord, toRiderRecord } from '@/features/users/domain/accounts'
export type {
  AccountListPayload,
  ManagedDriverPayload,
  ManagedRiderPayload,
} from '@/features/users/data/accounts-api'
export { useRiders } from '@/features/users/composables/use-riders'
export { useOperators, useRoles } from '@/features/users/composables/use-staff'
export type {
  ApplicationDocument,
  ApplicationDocumentSlot,
  ApplicationDocumentStatus,
  ApplicationStatus,
  DriverApplication,
  DriverRecord,
  DriverStatus,
  InviteOperatorInput,
  OperatorAccount,
  RbacRole,
  RiderRecord,
  RiderStanding,
  SaveRoleInput,
  UserActionResult,
} from '@/features/users/types'

export function resetUsersForTesting(): void {
  resetStaffForTesting()
}
