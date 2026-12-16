import { computed, type Ref } from 'vue'
import {
  fetchReviews,
  hideReviewComment,
  restoreReviewComment,
} from '@/features/support/data/reviews-api'
import { toReviewRecord } from '@/features/support/domain/review-records'
import type { ReviewRecord } from '@/features/support/types'
import {
  actionFailure,
  attemptAction,
  pagedListState,
  usePagedList,
  type ActionResult,
} from '@/shared'

export const REVIEWS_REFRESH_MS = 60_000

export interface ReviewListOptions {
  search?: Ref<string>
}

export function useReviews(options: ReviewListOptions = {}) {
  const list = usePagedList(fetchReviews, {
    sharedKey: 'reviews',
    idOf: (review) => `${review.kind}:${review.id}`,
    search: options.search,
    intervalMs: REVIEWS_REFRESH_MS,
    fallbackError: 'Unable to load reviews. Check your connection and try again.',
  })
  const reviews = computed<ReviewRecord[]>(() => list.items.value.map(toReviewRecord))

  async function hideComment(target: ReviewRecord, rawReason: string): Promise<ActionResult> {
    const reason = rawReason.trim()
    if (!reason) return actionFailure('Add a reason for hiding this comment.')
    const attempt = await attemptAction(
      () => hideReviewComment(target.reviewId, reason),
      'Unable to hide this comment. Try again.',
    )
    if (attempt.ok) await list.refresh()
    return attempt
  }

  async function restoreComment(target: ReviewRecord): Promise<ActionResult> {
    const attempt = await attemptAction(
      () => restoreReviewComment(target.reviewId),
      'Unable to restore this comment. Try again.',
    )
    if (attempt.ok) await list.refresh()
    return attempt
  }

  return {
    reviews,
    ...pagedListState(list),
    hideComment,
    restoreComment,
  }
}
