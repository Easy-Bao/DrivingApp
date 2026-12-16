import { httpClient } from '@/core/http/http-client'
import { withListQuery, type ListPagePayload, type ListPageRequest } from '@/core/http/list-query'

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

export function fetchReviews(
  request: ListPageRequest = {},
): Promise<ListPagePayload<ReviewPayload>> {
  return httpClient<ListPagePayload<ReviewPayload>>(withListQuery('/v1/admin/reviews', request))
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
