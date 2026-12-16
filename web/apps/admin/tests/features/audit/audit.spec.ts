import { describe, expect, it } from 'vitest'
import { auditActionLabel, auditTargetLabel, toAuditEntry } from '@/features/audit'
import { auditPayload } from '../../support/fake-audit-server'

describe('features/audit', () => {
  it('turns server events into readable entries', () => {
    expect(toAuditEntry(auditPayload())).toMatchObject({
      id: 'AUD-7',
      actorName: 'Ops Admin',
      actorRoleLabel: 'Admin',
      actionLabel: 'Resolved a settlement',
      target: 'Settlement STL-16',
      tone: 'neutral',
    })
    expect(
      toAuditEntry(
        auditPayload({
          action: 'ride.cancelled',
          actor_role: 'passenger',
          target_type: 'ride',
          target_id: '41',
        }),
      ),
    ).toMatchObject({
      actorRoleLabel: 'Rider',
      actionLabel: 'Cancelled a trip',
      target: 'Trip #41',
    })
    expect(
      toAuditEntry(
        auditPayload({ action: 'pricing.updated', target_type: 'pricing', target_id: '' }),
      ),
    ).toMatchObject({ target: 'Pricing', tone: 'warning' })
    expect(toAuditEntry(auditPayload({ actor_name: '', actor_role: 'robot' }))).toMatchObject({
      actorName: 'User 9',
      actorRoleLabel: 'User',
    })
    expect(auditActionLabel('wallet.top_up')).toBe('Wallet top up')
    expect(auditTargetLabel('payout', '3')).toBe('Payout #3')
  })
})
