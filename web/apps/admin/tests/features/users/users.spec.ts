import { describe, expect, it } from 'vitest'
import {
  toDriverRecord,
  toOperatorRecord,
  toRiderRecord,
  useDrivers,
  useOperators,
  useRiders,
} from '@/features/users'
import {
  driverPayload,
  installFakeAccountsServer,
  operatorPayload,
  riderPayload,
} from '../../support/fake-accounts-server'

describe('features/users domain & composables', () => {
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

  it('requires a reason before suspending drivers and riders', async () => {
    installFakeAccountsServer({ drivers: [driverPayload()], riders: [riderPayload()] })
    const { drivers, refresh: refreshDrivers, suspendDriver, reactivateDriver } = useDrivers()
    const { riders, refresh: refreshRiders, suspendRider, reactivateRider } = useRiders()
    await Promise.all([refreshDrivers(), refreshRiders()])

    const driver = drivers.value[0]!
    expect((await suspendDriver(driver, '  ')).ok).toBe(false)
    expect((await suspendDriver(driver, 'Repeated declines')).ok).toBe(true)
    expect(drivers.value[0]?.status).toBe('Suspended')
    expect((await suspendDriver(drivers.value[0]!, 'Again')).ok).toBe(false)
    expect((await reactivateDriver(drivers.value[0]!)).ok).toBe(true)

    expect((await suspendRider(riders.value[0]!, 'Chargeback')).ok).toBe(true)
    expect(riders.value[0]?.standing).toBe('Suspended')
    expect((await reactivateRider(riders.value[0]!)).ok).toBe(true)
    expect(riders.value[0]?.standing).toBe('Active')
  })

  it('maps operators and suspends only other admins', async () => {
    installFakeAccountsServer({
      operators: [operatorPayload({ id: 9, name: 'Ops Admin', is_you: true }), operatorPayload()],
    })
    const { operators, refresh, suspendOperator, reactivateOperator } = useOperators()
    await refresh()

    expect(toOperatorRecord(operatorPayload({ name: '', last_active_at: null }))).toMatchObject({
      id: 'OPR-12',
      name: 'second@example.test',
      lastActiveAt: '',
      standing: 'Active',
    })
    const [self, other] = operators.value
    expect((await suspendOperator(self!, 'Testing')).ok).toBe(false)
    expect((await suspendOperator(other!, '  ')).ok).toBe(false)
    expect((await suspendOperator(other!, 'Left the team')).ok).toBe(true)
    expect(operators.value[1]?.standing).toBe('Suspended')
    expect(operators.value[1]?.suspensionReason).toBe('Left the team')
    expect((await reactivateOperator(operators.value[1]!)).ok).toBe(true)
    expect(operators.value[1]?.standing).toBe('Active')
  })
})
