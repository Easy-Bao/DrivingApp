import type { AnnouncementPayload } from '@/features/announcements/data/announcements-api'
import type {
  AnnouncementAudience,
  AnnouncementDraft,
  AnnouncementRecord,
} from '@/features/announcements/types'

// Mirrors the server's announcement rules so the form explains mistakes before sending.
export const MAX_ANNOUNCEMENT_TITLE_LENGTH = 80
export const MAX_ANNOUNCEMENT_BODY_LENGTH = 500

export const ANNOUNCEMENT_AUDIENCES: readonly {
  value: AnnouncementAudience
  label: string
  recipients: string
}[] = [
  { value: 'drivers', label: 'Drivers', recipients: 'every active driver' },
  { value: 'riders', label: 'Riders', recipients: 'every active rider' },
  { value: 'everyone', label: 'Everyone', recipients: 'every active driver and rider' },
]

export function audienceLabel(audience: AnnouncementAudience): string {
  return ANNOUNCEMENT_AUDIENCES.find((option) => option.value === audience)?.label ?? audience
}

export function audienceRecipients(audience: AnnouncementAudience): string {
  return ANNOUNCEMENT_AUDIENCES.find((option) => option.value === audience)?.recipients ?? audience
}

// Go's unicode.IsSpace, which the server trims with; JavaScript's \s adds U+FEFF and misses U+0085.
const SERVER_SPACE =
  '[\\t\\n\\v\\f\\r \\u0085\\u00a0\\u1680\\u2000-\\u200a\\u2028\\u2029\\u202f\\u205f\\u3000]+'
const EDGE_SPACES = new RegExp(`^${SERVER_SPACE}|${SERVER_SPACE}$`, 'g')
const INNER_SPACES = new RegExp(SERVER_SPACE, 'g')

export function tidyBody(value: string): string {
  return value.replace(EDGE_SPACES, '')
}

export function tidyTitle(value: string): string {
  return tidyBody(value).replace(INNER_SPACES, ' ')
}

export function characterCount(value: string): number {
  return [...value].length
}

export function toAnnouncementDraft(
  input: AnnouncementDraft,
): { ok: true; draft: AnnouncementDraft } | { ok: false; error: string } {
  const title = tidyTitle(input.title)
  const body = tidyBody(input.body)
  if (!ANNOUNCEMENT_AUDIENCES.some((option) => option.value === input.audience)) {
    return { ok: false, error: 'Choose who receives the announcement.' }
  }
  if (!title) return { ok: false, error: 'Write a title.' }
  if (characterCount(title) > MAX_ANNOUNCEMENT_TITLE_LENGTH) {
    return {
      ok: false,
      error: `Keep the title to ${MAX_ANNOUNCEMENT_TITLE_LENGTH} characters or fewer.`,
    }
  }
  if (!body) return { ok: false, error: 'Write a message.' }
  if (characterCount(body) > MAX_ANNOUNCEMENT_BODY_LENGTH) {
    return {
      ok: false,
      error: `Keep the message to ${MAX_ANNOUNCEMENT_BODY_LENGTH} characters or fewer.`,
    }
  }
  return { ok: true, draft: { audience: input.audience, title, body } }
}

export function toAnnouncementRecord(payload: AnnouncementPayload): AnnouncementRecord {
  return {
    id: payload.id,
    audience: payload.audience,
    audienceLabel: audienceLabel(payload.audience),
    title: payload.title,
    body: payload.body,
    recipientCount: payload.recipient_count,
    sentByName: payload.sent_by_name || 'A removed admin',
    createdAt: payload.created_at,
  }
}
