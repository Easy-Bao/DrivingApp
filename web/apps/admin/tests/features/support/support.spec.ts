import { describe, expect, it } from 'vitest'
import { toReviewRecord } from '@/features/support'
import { reviewPayload } from '../../support/fake-reviews-server'

describe('support feature stores', () => {
  it('maps live reviews and only lets admins moderate comments about drivers', () => {
    expect(toReviewRecord(reviewPayload())).toMatchObject({
      id: 'RVD-5',
      about: 'driver',
      author: 'Althea Villanueva',
      subject: 'Brandon Lee',
      canModerate: true,
    })
    expect(toReviewRecord(reviewPayload({ comment: '  ' })).canModerate).toBe(false)
    expect(
      toReviewRecord(reviewPayload({ kind: 'driver', author_name: '', subject_name: '' })),
    ).toMatchObject({
      id: 'RVR-5',
      about: 'rider',
      author: 'Driver',
      subject: 'Rider',
      canModerate: false,
    })
  })
})
