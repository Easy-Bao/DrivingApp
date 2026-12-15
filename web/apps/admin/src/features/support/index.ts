import { resetFaqArticlesForTesting } from '@/features/support/composables/use-faq-articles'

export type {
  FaqArticle,
  FaqAudience,
  FaqCategory,
  ReviewAbout,
  ReviewRecord,
  SaveFaqInput,
  SupportActionResult,
} from '@/features/support/types'
export type { ReviewPayload } from '@/features/support/data/reviews-api'

export { toReviewRecord } from '@/features/support/domain/review-records'
export { REVIEWS_REFRESH_MS, useReviewModeration } from '@/features/support/composables/use-reviews'
export { useFaqArticles } from '@/features/support/composables/use-faq-articles'

export function resetSupportForTesting(): void {
  resetFaqArticlesForTesting()
}
