export type {
  AnnouncementAudience,
  AnnouncementDraft,
  AnnouncementRecord,
} from '@/features/announcements/types'
export type { AnnouncementPayload } from '@/features/announcements/data/announcements-api'
export {
  ANNOUNCEMENT_AUDIENCES,
  MAX_ANNOUNCEMENT_BODY_LENGTH,
  MAX_ANNOUNCEMENT_TITLE_LENGTH,
  audienceRecipients,
  tidyBody,
  tidyTitle,
  characterCount,
  toAnnouncementDraft,
  toAnnouncementRecord,
} from '@/features/announcements/domain/announcements'
export { useAnnouncements } from '@/features/announcements/composables/use-announcements'
