import type { ReviewPayload } from '@/features/support/data/reviews-api'
import type { ReviewRecord } from '@/features/support/types'

export function toReviewRecord(payload: ReviewPayload): ReviewRecord {
  const aboutDriver = payload.kind !== 'driver'
  return {
    id: `${aboutDriver ? 'RVD' : 'RVR'}-${payload.id}`,
    reviewId: payload.id,
    about: aboutDriver ? 'driver' : 'rider',
    tripId: payload.reference,
    author: payload.author_name || (aboutDriver ? 'Rider' : 'Driver'),
    subject: payload.subject_name || (aboutDriver ? 'Driver' : 'Rider'),
    rating: payload.rating,
    comment: payload.comment,
    createdAt: payload.created_at,
    hidden: payload.hidden,
    hiddenReason: payload.hidden_reason,
    hiddenAt: payload.hidden_at ?? '',
    hiddenBy: payload.hidden_by_name,
    canModerate: aboutDriver && payload.comment.trim().length > 0,
  }
}
