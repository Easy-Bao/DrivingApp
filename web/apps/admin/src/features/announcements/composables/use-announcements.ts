import { computed } from 'vue'
import {
  fetchAnnouncements,
  sendAnnouncement,
} from '@/features/announcements/data/announcements-api'
import {
  toAnnouncementDraft,
  toAnnouncementRecord,
} from '@/features/announcements/domain/announcements'
import type { AnnouncementDraft, AnnouncementRecord } from '@/features/announcements/types'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'

export function useAnnouncements() {
  const resource = useSharedLiveResource('announcements', fetchAnnouncements, {
    fallbackError: 'Unable to load announcements. Check your connection and try again.',
  })
  const announcements = computed<AnnouncementRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toAnnouncementRecord),
  )

  async function send(input: AnnouncementDraft): Promise<ActionResult<{ message: string }>> {
    const checked = toAnnouncementDraft(input)
    if (!checked.ok) return actionFailure(checked.error)
    const attempt = await attemptAction(
      () => sendAnnouncement(checked.draft),
      'Unable to send this announcement. Try again.',
    )
    if (!attempt.ok) return attempt
    await resource.refresh()
    const count = attempt.value.recipient_count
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
