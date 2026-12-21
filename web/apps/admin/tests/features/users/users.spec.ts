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
import { toInternationalPhone, toNewOperatorPayload } from '@/features/users/domain/accounts'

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

describe('features/users new operator rules', () => {
  const valid = {
    name: 'Maria Santos',
    email: 'maria@example.test',
    phone: '+639171234568',
    password: 'correct-horse',
  }

  it('turns local Philippine numbers into international ones', () => {
    expect(toInternationalPhone('0917-123 4568')).toBe('+639171234568')
    expect(toInternationalPhone('+63 917 123 4568')).toBe('+639171234568')
    expect(toInternationalPhone('12345')).toBe('12345')
    expect(toInternationalPhone('+63(0)9171234568')).toBe('+639171234568')
  })

  it('mirrors the server rules for a new admin account', () => {
    expect(toNewOperatorPayload({ ...valid, email: ' Maria@Example.TEST ' })).toEqual({
      ok: true,
      payload: valid,
    })
    for (const [input, error] of [
      [{ name: '   ' }, 'Enter their name.'],
      [{ name: 'x'.repeat(101) }, 'Keep the name under 100 characters.'],
      [{ email: 'nope' }, 'Enter a valid email address.'],
      [{ email: `${'a'.repeat(245)}@example.test` }, 'Enter a valid email address.'],
      [{ phone: '12345' }, 'Enter a phone number'],
      [{ password: 'short' }, 'at least 8 characters'],
      [{ password: 'é'.repeat(37) }, 'Use a shorter password.'],
    ] as const) {
      const result = toNewOperatorPayload({ ...valid, ...input })
      expect(result.ok).toBe(false)
      expect(result.ok ? '' : result.error).toContain(error)
    }
    // The server counts bytes: four two-byte letters meet its 8-byte minimum.
    expect(toNewOperatorPayload({ ...valid, password: 'éøüñ' }).ok).toBe(true)
  })
})
