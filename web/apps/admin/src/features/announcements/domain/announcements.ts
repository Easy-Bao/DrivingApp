import type { AnnouncementPayload } from '@/features/announcements/data/announcements-api'
import type {
  AnnouncementAudience,
  AnnouncementDraft,
  AnnouncementRecord,
} from '@/features/announcements/types'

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

function findAudience(audience: AnnouncementAudience) {
  return ANNOUNCEMENT_AUDIENCES.find((option) => option.value === audience)
}

export function audienceLabel(audience: AnnouncementAudience): string {
  return findAudience(audience)?.label ?? audience
}

export function audienceRecipients(audience: AnnouncementAudience): string {
  return findAudience(audience)?.recipients ?? audience
}

const SERVER_WHITESPACE =
  '[\\t\\n\\v\\f\\r \\u0085\\u00a0\\u1680\\u2000-\\u200a\\u2028\\u2029\\u202f\\u205f\\u3000]+'
const EDGE_WHITESPACE = new RegExp(`^${SERVER_WHITESPACE}|${SERVER_WHITESPACE}$`, 'g')
const INNER_WHITESPACE = new RegExp(SERVER_WHITESPACE, 'g')

export function normalizeAnnouncementBody(value: string): string {
  return value.replace(EDGE_WHITESPACE, '')
}

export function normalizeAnnouncementTitle(value: string): string {
  return normalizeAnnouncementBody(value).replace(INNER_WHITESPACE, ' ')
}

export function characterCount(value: string): number {
  return [...value].length
}

export function validateAnnouncementDraft(
  input: AnnouncementDraft,
): { ok: true; draft: AnnouncementDraft } | { ok: false; error: string } {
  if (!findAudience(input.audience)) {
    return { ok: false, error: 'Choose who receives the announcement.' }
  }
  const title = normalizeAnnouncementTitle(input.title)
  if (!title) return { ok: false, error: 'Write a title.' }
  if (characterCount(title) > MAX_ANNOUNCEMENT_TITLE_LENGTH) {
    return {
      ok: false,
      error: `Keep the title to ${MAX_ANNOUNCEMENT_TITLE_LENGTH} characters or fewer.`,
    }
  }
  const body = normalizeAnnouncementBody(input.body)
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
