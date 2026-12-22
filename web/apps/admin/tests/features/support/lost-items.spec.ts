import { describe, expect, it } from 'vitest'
import { lostItemStatusTone, toLostItemRecord } from '@/features/support/domain/lost-item-records'

describe('support/lost item records', () => {
  const payload = {
    id: 3,
    ride_id: 41,
    reference: '',
    description: 'Phone charger',
    status: 'not_found' as const,
    driver_note: 'Checked the seats.',
    reported_at: '2026-12-21T04:00:00Z',
    responded_at: '2026-12-21T05:00:00Z',
    rider: { id: 5, name: '', phone: '+639170000011' },
    driver: { id: 6, name: 'Ben Cruz', phone: '+639170000012' },
    pickup: 'Plaza',
    dropoff: '',
  }

  it('fills gaps so every row stays readable', () => {
    expect(toLostItemRecord(payload)).toMatchObject({
      tripReference: 'Trip 41',
      route: 'Plaza',
      riderName: 'Rider 5',
      driverName: 'Ben Cruz',
      status: 'not_found',
    })
  })

  it('colours each answer', () => {
    expect(lostItemStatusTone('pending')).toBe('warning')
    expect(lostItemStatusTone('found')).toBe('success')
    expect(lostItemStatusTone('not_found')).toBe('neutral')
  })
})
