import { computed } from 'vue'
import { HttpClientError } from '@/core/http/http-client'
import {
  fetchAnnouncements,
  sendAnnouncement,
  type AnnouncementPayload,
} from '@/features/announcements/data/announcements-api'
import {
  toAnnouncementRecord,
  validateAnnouncementDraft,
} from '@/features/announcements/domain/announcements'
import type { AnnouncementDraft, AnnouncementRecord } from '@/features/announcements/types'
import { actionFailure, describeError, useSharedLiveResource, type ActionResult } from '@/shared'

const UNCONFIRMED_SEND =
  'No reply came back, so this may already be sent. Check Sent Announcements below before sending again.'

export function useAnnouncements() {
  const resource = useSharedLiveResource('announcements', fetchAnnouncements, {
    fallbackError: 'Unable to load announcements. Check your connection and try again.',
  })
  const announcements = computed<AnnouncementRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toAnnouncementRecord),
  )
  let pendingSend: { fingerprint: string; key: string } | undefined

  function idempotencyKeyFor(draft: AnnouncementDraft): string {
    const fingerprint = JSON.stringify(draft)
    if (pendingSend?.fingerprint !== fingerprint) {
      pendingSend = { fingerprint, key: crypto.randomUUID() }
    }
    return pendingSend.key
  }

  async function send(input: AnnouncementDraft): Promise<ActionResult<{ message: string }>> {
    const checked = validateAnnouncementDraft(input)
    if (!checked.ok) return actionFailure(checked.error)
    let sent: AnnouncementPayload
    try {
      sent = await sendAnnouncement(checked.draft, idempotencyKeyFor(checked.draft))
    } catch (cause) {
      await resource.refresh()
      return actionFailure(
        cause instanceof HttpClientError
          ? describeError(cause, UNCONFIRMED_SEND)
          : UNCONFIRMED_SEND,
      )
    }
    pendingSend = undefined
    await resource.refresh()
    const count = sent.recipient_count
    return {
      ok: true,
      message: `Added to ${count} ${count === 1 ? 'inbox' : 'inboxes'}.`,
    }
  }

  return {
    announcements,
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    send,
  }
}
