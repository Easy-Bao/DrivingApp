import { httpClient } from '@/core/http/http-client'

export interface ReviewPayload {
  kind: string
  id: number
  ride_id: number
  reference: string
  author_id: number
  author_name: string
  subject_id: number
  subject_name: string
  rating: number
  comment: string
  created_at: string
  hidden: boolean
  hidden_reason: string
  hidden_at: string | null
  hidden_by_name: string
}

export interface ReviewListPayload {
  items: ReviewPayload[]
  has_more: boolean
}

export function fetchReviews(): Promise<ReviewListPayload> {
  return httpClient<ReviewListPayload>('/v1/admin/reviews')
}

export function hideReviewComment(reviewId: number, reason: string): Promise<void> {
  return httpClient<void>(`/v1/admin/reviews/${reviewId}/hide`, {
    method: 'POST',
    body: JSON.stringify({ reason }),
  })
}

export function restoreReviewComment(reviewId: number): Promise<void> {
  return httpClient<void>(`/v1/admin/reviews/${reviewId}/restore`, { method: 'POST' })
}
