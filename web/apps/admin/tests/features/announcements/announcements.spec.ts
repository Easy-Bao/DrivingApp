import { describe, expect, it } from 'vitest'
import { toAnnouncementDraft, toAnnouncementRecord } from '@/features/announcements'

describe('features/announcements rules', () => {
  const valid = {
    audience: 'drivers',
    title: 'Pilot starts Monday',
    body: 'Update the app.',
  } as const

  it('tidies a valid draft the way the server does', () => {
    expect(
      toAnnouncementDraft({
        ...valid,
        title: '  Pilot   starts Monday ',
        body: '\n Update the app. \n',
      }),
    ).toEqual({ ok: true, draft: valid })
  })

  it('explains each mistake before sending', () => {
    for (const [input, error] of [
      [{ audience: 'admins' }, 'Choose who receives'],
      [{ title: '   ' }, 'Write a title.'],
      [{ title: 'é'.repeat(81) }, '80 characters or fewer'],
      [{ body: '  ' }, 'Write a message.'],
      [{ body: 'a'.repeat(501) }, '500 characters or fewer'],
    ] as const) {
      const result = toAnnouncementDraft({ ...valid, ...input } as never)
      expect(result.ok).toBe(false)
      expect(result.ok ? '' : result.error).toContain(error)
    }
    expect(toAnnouncementDraft({ ...valid, title: 'é'.repeat(80) }).ok).toBe(true)
  })

  it('treats the same characters as spaces as the server does', () => {
    // Go's unicode.IsSpace counts U+0085 but not U+FEFF; JavaScript's \s is the other way round.
    expect(toAnnouncementDraft({ ...valid, title: '\u0085' }).ok).toBe(false)
    expect(toAnnouncementDraft({ ...valid, title: 'A\u0085\u0085B' })).toMatchObject({
      ok: true,
      draft: { title: 'A B' },
    })
    expect(toAnnouncementDraft({ ...valid, title: '\ufeff' }).ok).toBe(true)
    expect(toAnnouncementDraft({ ...valid, body: '\u0085x\u0085' })).toMatchObject({
      ok: true,
      draft: { body: 'x' },
    })
  })

  it('maps sent announcements for the history table', () => {
    expect(
      toAnnouncementRecord({
        id: 3,
        audience: 'everyone',
        title: 'Hello',
        body: 'Hi all',
        recipient_count: 40,
        sent_by_name: '',
        created_at: '2026-12-21T04:00:00Z',
      }),
    ).toMatchObject({
      audienceLabel: 'Everyone',
      recipientCount: 40,
      sentByName: 'A removed admin',
    })
  })
})
