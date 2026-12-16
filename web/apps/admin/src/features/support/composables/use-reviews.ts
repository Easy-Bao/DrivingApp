import { computed } from 'vue'
import {
  fetchReviews,
  hideReviewComment,
  restoreReviewComment,
} from '@/features/support/data/reviews-api'
import { toReviewRecord } from '@/features/support/domain/review-records'
import type { ReviewRecord } from '@/features/support/types'
import { actionFailure, attemptAction, useSharedLiveResource, type ActionResult } from '@/shared'

export const REVIEWS_REFRESH_MS = 60_000

export function useReviewModeration() {
  const resource = useSharedLiveResource('reviews', fetchReviews, {
    intervalMs: REVIEWS_REFRESH_MS,
    fallbackError: 'Unable to load reviews. Check your connection and try again.',
  })
  const reviews = computed<ReviewRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toReviewRecord),
  )

  async function hideComment(target: ReviewRecord, rawReason: string): Promise<ActionResult> {
    const reason = rawReason.trim()
    if (!reason) return actionFailure('Add a reason for hiding this comment.')
    const attempt = await attemptAction(
      () => hideReviewComment(target.reviewId, reason),
      'Unable to hide this comment. Try again.',
    )
    if (attempt.ok) await resource.refresh()
    return attempt
  }

  async function restoreComment(target: ReviewRecord): Promise<ActionResult> {
    const attempt = await attemptAction(
      () => restoreReviewComment(target.reviewId),
      'Unable to restore this comment. Try again.',
    )
    if (attempt.ok) await resource.refresh()
    return attempt
  }

  return {
    reviews,
    hasMore: computed(() => resource.data.value?.has_more ?? false),
    loaded: computed(() => resource.data.value !== null),
    loading: resource.loading,
    error: resource.error,
    refresh: resource.refresh,
    hideComment,
    restoreComment,
  }
}
