import { computed } from 'vue'
import { HttpClientError } from '@/core/http/http-client'
import {
  fetchAnnouncements,
  sendAnnouncement,
} from '@/features/announcements/data/announcements-api'
import {
  toAnnouncementDraft,
  toAnnouncementRecord,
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
  let pendingSend: { draft: string; key: string } | undefined

  async function send(input: AnnouncementDraft): Promise<ActionResult<{ message: string }>> {
    const checked = toAnnouncementDraft(input)
    if (!checked.ok) return actionFailure(checked.error)
    let count: number
    try {
      const draft = JSON.stringify(checked.draft)
      if (pendingSend?.draft !== draft) pendingSend = { draft, key: crypto.randomUUID() }
      count = (await sendAnnouncement(checked.draft, pendingSend.key)).recipient_count
      pendingSend = undefined
    } catch (cause) {
      // A lost reply can hide a send that went through, and a resend would notify everyone twice.
      await resource.refresh()
      return actionFailure(
        cause instanceof HttpClientError
          ? describeError(cause, UNCONFIRMED_SEND)
          : UNCONFIRMED_SEND,
      )
    }
    await resource.refresh()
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
