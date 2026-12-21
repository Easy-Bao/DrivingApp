export type AnnouncementAudience = 'drivers' | 'riders' | 'everyone'

export interface AnnouncementDraft {
  audience: AnnouncementAudience
  title: string
  body: string
}

export interface AnnouncementRecord {
  id: number
  audience: AnnouncementAudience
  audienceLabel: string
  title: string
  body: string
  recipientCount: number
  sentByName: string
  createdAt: string
}
