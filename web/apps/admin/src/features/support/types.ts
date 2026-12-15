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

export type FaqCategory = 'Fare Bidding' | 'Driver Top-Ups' | 'Safety & SOS' | 'Documents & TODA'

export type FaqAudience = 'Passenger' | 'Driver'

export interface FaqArticle {
  id: string
  category: FaqCategory
  audience: FaqAudience
  question: string
  answer: string
  views: number
  isPublished: boolean
}

export interface SaveFaqInput {
  id?: string
  category: FaqCategory
  audience: FaqAudience
  question: string
  answer: string
}

export type SupportActionResult = { ok: true } | { ok: false; error: string }
