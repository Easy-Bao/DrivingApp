import { beforeEach, describe, expect, it } from 'vitest'
import { resetSettingsForTesting, useAuditLogs } from '@/features/settings'
import { resetSupportForTesting, toReviewRecord, useFaqArticles } from '@/features/support'
import { reviewPayload } from '../../support/fake-reviews-server'

describe('support feature stores', () => {
  beforeEach(() => {
    resetSettingsForTesting()
    resetSupportForTesting()
  })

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

  it('creates, updates, and toggles FAQ articles with unique IDs and audit trails', () => {
    const { faqs, saveFaq, togglePublished } = useFaqArticles()
    const { logs } = useAuditLogs()

    const created = saveFaq({
      category: 'Safety & SOS',
      audience: 'Driver',
      question: 'How should drivers respond to SOS escalations?',
      answer: 'Stop safely at the nearest lighted curb and await Pagadian Emergency Desk contact.',
    })
    expect(created.ok).toBe(true)
    expect(faqs.value[0]!.id).toBe('FAQ-05')
    expect(logs.value[0]!.action).toBe('FAQ_CREATED')

    const edited = saveFaq({
      id: 'FAQ-05',
      category: 'Safety & SOS',
      audience: 'Driver',
      question: 'How should drivers respond during SOS activation?',
      answer: 'Pull over safely and keep dispatch line open for CDRRMO verification.',
    })
    expect(edited.ok).toBe(true)
    expect(faqs.value[0]!.question).toContain('SOS activation')
    expect(logs.value[0]!.action).toBe('FAQ_UPDATED')

    const toggled = togglePublished('FAQ-05')
    expect(toggled.ok).toBe(true)
    expect(faqs.value[0]!.isPublished).toBe(false)
    expect(logs.value[0]!.action).toBe('FAQ_VISIBILITY_TOGGLED')
  })
})
