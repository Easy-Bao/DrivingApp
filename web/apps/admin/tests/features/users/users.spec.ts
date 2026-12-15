import { beforeEach, describe, expect, it } from 'vitest'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import {
  resetUsersForTesting,
  toDriverRecord,
  toRiderRecord,
  useDrivers,
  useOperators,
  useRiders,
  useRoles,
} from '@/features/users'
import {
  driverPayload,
  installFakeAccountsServer,
  riderPayload,
} from '../../support/fake-accounts-server'

describe('features/users domain & composables', () => {
  beforeEach(() => {
    resetSettingsForTesting()
    resetUsersForTesting()
  })

  it('maps live driver and rider accounts', () => {
    const driver = toDriverRecord(driverPayload({ verified: false, plate_number: '' }))
    expect(driver).toMatchObject({
      id: 'DRV-32',
      status: 'Unverified',
      walletBalanceCentavos: 42050,
    })
    expect(toDriverRecord(driverPayload({ account_status: 'suspended' })).status).toBe('Suspended')
    expect(toRiderRecord(riderPayload({ name: '' })).name).toBe('althea@example.test')
  })

  it('requires a reason before suspending and logs live account changes', async () => {
    installFakeAccountsServer({ drivers: [driverPayload()], riders: [riderPayload()] })
    const { drivers, refresh: refreshDrivers, suspendDriver, reactivateDriver } = useDrivers()
    const { riders, refresh: refreshRiders, suspendRider, reinstateRider } = useRiders()
    const { logs } = useAuditLogs()
    await Promise.all([refreshDrivers(), refreshRiders()])

    const driver = drivers.value[0]!
    expect((await suspendDriver(driver, '  ')).ok).toBe(false)
    expect((await suspendDriver(driver, 'Repeated declines')).ok).toBe(true)
    expect(drivers.value[0]?.status).toBe('Suspended')
    expect(logs.value[0]?.action).toBe('DRIVER_SUSPENDED')
    expect((await suspendDriver(drivers.value[0]!, 'Again')).ok).toBe(false)
    expect((await reactivateDriver(drivers.value[0]!)).ok).toBe(true)
    expect(logs.value[0]?.action).toBe('DRIVER_REACTIVATED')

    expect((await suspendRider(riders.value[0]!, 'Chargeback')).ok).toBe(true)
    expect(riders.value[0]?.standing).toBe('Suspended')
    expect((await reinstateRider(riders.value[0]!)).ok).toBe(true)
    expect(riders.value[0]?.standing).toBe('Active')
    expect(logs.value[0]?.action).toBe('RIDER_REINSTATED')
  })

  it('protects root operator account and records RBAC/operator audit events', () => {
    const { operators, updateOperatorRole, toggleOperatorMfa, inviteOperator, suspendOperator } =
      useOperators()
    const { roles, saveRole } = useRoles()
    const { logs } = useAuditLogs()

    const rootUpdate = updateOperatorRole('ADM-001', 'Support')
    expect(rootUpdate.ok).toBe(false)
    const rootSuspend = suspendOperator('ADM-001')
    expect(rootSuspend.ok).toBe(false)

    const invite = inviteOperator({
      name: 'Marco Dizon',
      email: 'marco.dizon@pagadian.ph',
      role: 'Support',
    })
    expect(invite.ok).toBe(true)
    expect(operators.value.some((op) => op.email === 'marco.dizon@pagadian.ph')).toBe(true)
    expect(logs.value[0]?.action).toBe('OPERATOR_INVITED')

    expect(toggleOperatorMfa('ADM-002').ok).toBe(true)
    expect(logs.value[0]?.action).toBe('OPERATOR_MFA_UPDATED')

    const saved = saveRole({
      name: 'Night Shift Dispatch',
      description: 'Monitor overnight trips',
      scopes: ['view:overview', 'view:trips'],
    })
    expect(saved.ok).toBe(true)
    expect(roles.value.some((role) => role.name === 'Night Shift Dispatch')).toBe(true)
    expect(logs.value[0]?.action).toBe('RBAC_ROLE_CREATED')
  })
})
