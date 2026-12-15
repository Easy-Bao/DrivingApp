import { computed } from 'vue'
import { useAuditLogs } from '@/features/settings'
import {
  fetchReviews,
  hideReviewComment,
  restoreReviewComment,
} from '@/features/support/data/reviews-api'
import { toReviewRecord } from '@/features/support/domain/review-records'
import type { ReviewRecord, SupportActionResult } from '@/features/support/types'
import { describeLoadError, useSharedLiveResource } from '@/shared'

export const REVIEWS_REFRESH_MS = 60_000

export function useReviewModeration() {
  const { appendAuditLog } = useAuditLogs()
  const resource = useSharedLiveResource('reviews', fetchReviews, {
    intervalMs: REVIEWS_REFRESH_MS,
    fallbackError: 'Unable to load reviews. Check your connection and try again.',
  })
  const reviews = computed<ReviewRecord[]>(() =>
    (resource.data.value?.items ?? []).map(toReviewRecord),
  )

  async function hideComment(
    target: ReviewRecord,
    rawReason: string,
  ): Promise<SupportActionResult> {
    const reason = rawReason.trim()
    if (!reason) return { ok: false, error: 'Add a reason for hiding this comment.' }
    try {
      await hideReviewComment(target.reviewId, reason)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to hide this comment. Try again.'),
      }
    }
    appendAuditLog({
      action: 'REVIEW_COMMENT_HIDDEN',
      targetEntity: `${target.id} (${target.tripId})`,
      severity: 'Warning',
      payload: { reason },
    })
    await resource.refresh()
    return { ok: true }
  }

  async function restoreComment(target: ReviewRecord): Promise<SupportActionResult> {
    try {
      await restoreReviewComment(target.reviewId)
    } catch (error) {
      return {
        ok: false,
        error: describeLoadError(error, 'Unable to restore this comment. Try again.'),
      }
    }
    appendAuditLog({
      action: 'REVIEW_COMMENT_RESTORED',
      targetEntity: `${target.id} (${target.tripId})`,
      severity: 'Info',
      payload: {},
    })
    await resource.refresh()
    return { ok: true }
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
