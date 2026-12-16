export type ReviewAbout = 'driver' | 'rider'

export interface ReviewRecord {
  id: string
  reviewId: number
  about: ReviewAbout
  tripId: string
  author: string
  subject: string
  rating: number
  comment: string
  createdAt: string
  hidden: boolean
  hiddenReason: string
  hiddenAt: string
  hiddenBy: string
  canModerate: boolean
}

export type SupportActionResult = { ok: true } | { ok: false; error: string }
