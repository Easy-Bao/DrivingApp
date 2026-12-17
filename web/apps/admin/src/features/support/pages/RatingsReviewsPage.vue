<script setup lang="ts">
import { computed, ref } from 'vue'
import { useReviews, type ReviewAbout, type ReviewRecord } from '@/features/support'
import {
  BaseSelect,
  ConfirmDialog,
  EmptyTableRow,
  formatTimestamp,
  LoadErrorBanner,
  LoadMoreFooter,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  useDataTable,
  useToast,
} from '@/shared'

type ReviewFilter = 'all' | 'comments' | 'low' | 'hidden'

const searchQuery = ref('')
const {
  reviews,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
  hideComment,
  restoreComment,
} = useReviews({ search: searchQuery })
const aboutFilter = ref<'all' | ReviewAbout>('all')
const reviewFilter = ref<ReviewFilter>('all')
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const targetReview = ref<ReviewRecord | null>(null)
const pendingAction = ref<'hide' | 'restore'>('hide')
const dialogOpen = ref(false)
const moderationReason = ref('')
const submitting = ref(false)

const lowRatingCount = computed(() => reviews.value.filter((review) => review.rating <= 2).length)

const filteredReviews = computed(() => {
  return reviews.value.filter((review) => {
    const matchesAbout = aboutFilter.value === 'all' || review.about === aboutFilter.value
    const matchesFilter =
      reviewFilter.value === 'all' ||
      (reviewFilter.value === 'comments' && review.comment.trim().length > 0) ||
      (reviewFilter.value === 'low' && review.rating <= 2) ||
      (reviewFilter.value === 'hidden' && review.hidden)
    return matchesAbout && matchesFilter
  })
})

const hasActiveFilters = computed(
  () =>
    searchQuery.value.trim().length > 0 ||
    aboutFilter.value !== 'all' ||
    reviewFilter.value !== 'all',
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredReviews, {
  initialPageSize: 15,
  resetDeps: [searchQuery, aboutFilter, reviewFilter],
})

function resetFilters() {
  searchQuery.value = ''
  aboutFilter.value = 'all'
  reviewFilter.value = 'all'
}

function openModeration(entry: ReviewRecord, action: 'hide' | 'restore') {
  targetReview.value = entry
  pendingAction.value = action
  moderationReason.value = ''
  dialogOpen.value = true
}

async function confirmModeration() {
  const target = targetReview.value
  if (!target || submitting.value) return
  const action = pendingAction.value
  submitting.value = true
  try {
    const result =
      action === 'hide'
        ? await hideComment(target, moderationReason.value)
        : await restoreComment(target)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(action === 'hide' ? 'Comment hidden.' : 'Comment restored.', 'success')
    dialogOpen.value = false
    targetReview.value = null
    moderationReason.value = ''
  } finally {
    submitting.value = false
  }
}

function stars(rating: number): string {
  return `${Number.isInteger(rating) ? rating.toFixed(1) : rating.toFixed(2)} ★`
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Reviews"
      description="Ratings riders and drivers leave after each trip. Hide abusive comments about drivers."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
        <div class="flex flex-wrap items-center gap-3">
          <SearchField
            v-model="searchQuery"
            placeholder="Search trip, person or comment..."
            aria-label="Search reviews"
            class="md:w-72"
          />
          <span class="text-xs font-medium text-neutral-500 tabular-nums">
            {{ filteredReviews.length }} Reviews
          </span>
          <span
            v-if="lowRatingCount > 0"
            class="px-2.5 py-1 rounded-lg bg-amber-50 border border-amber-200 text-[11px] font-semibold text-amber-800 tabular-nums"
          >
            2 stars or less: {{ lowRatingCount }}
          </span>
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <BaseSelect
            v-model="aboutFilter"
            aria-label="Filter by who was rated"
            :options="[
              { label: 'All Reviews', value: 'all' },
              { label: 'About Drivers', value: 'driver' },
              { label: 'About Riders', value: 'rider' },
            ]"
          />
          <BaseSelect
            v-model="reviewFilter"
            aria-label="Filter reviews"
            :options="[
              { label: 'Any Rating', value: 'all' },
              { label: 'With Comment', value: 'comments' },
              { label: '2 Stars or Less', value: 'low' },
              { label: 'Hidden Comments', value: 'hidden' },
            ]"
          />
          <button
            v-if="hasActiveFilters"
            type="button"
            class="h-8 px-2.5 rounded-lg text-xs font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 cursor-pointer transition-colors"
            @click="resetFilters"
          >
            Reset
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="min-w-[840px] w-full text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead
            class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100 font-semibold"
          >
            <tr>
              <th class="py-3 px-4">Review &amp; Trip</th>
              <th class="py-3 px-4">Rated</th>
              <th class="py-3 px-4">Rating</th>
              <th class="py-3 px-4">Comment</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100">
            <tr
              v-for="review in paginatedItems"
              :key="review.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3.5 px-4">
                <div class="font-mono font-bold text-neutral-900">{{ review.id }}</div>
                <div class="text-[11px] font-mono text-neutral-500">
                  {{
                    [review.tripId, formatTimestamp(review.createdAt)].filter(Boolean).join(' · ')
                  }}
                </div>
              </td>
              <td class="py-3.5 px-4">
                <div class="font-semibold text-neutral-900">{{ review.subject }}</div>
                <div class="text-[11px] text-neutral-500">
                  {{ review.about === 'driver' ? 'Driver' : 'Rider' }} · by {{ review.author }}
                </div>
              </td>
              <td class="py-3.5 px-4 font-mono font-bold text-neutral-900 whitespace-nowrap">
                {{ stars(review.rating) }}
              </td>
              <td class="py-3.5 px-4 max-w-sm text-neutral-700">
                <div
                  v-if="review.comment"
                  class="line-clamp-3"
                  :class="review.hidden ? 'line-through text-neutral-400' : ''"
                  :title="review.comment"
                >
                  {{ review.comment }}
                </div>
                <div v-else class="text-neutral-400">No comment</div>
                <div v-if="review.hidden" class="mt-1 flex flex-wrap items-center gap-1.5">
                  <StatusBadge label="Hidden" tone="danger" />
                  <span class="text-[11px] text-neutral-500">
                    {{ review.hiddenReason }}
                    <template v-if="review.hiddenBy"> · {{ review.hiddenBy }}</template>
                  </span>
                </div>
              </td>
              <td class="py-3.5 px-4 text-right whitespace-nowrap">
                <template v-if="review.canModerate">
                  <button
                    v-if="review.hidden"
                    type="button"
                    class="px-2.5 py-1 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 cursor-pointer press"
                    @click="openModeration(review, 'restore')"
                  >
                    Restore
                  </button>
                  <button
                    v-else
                    type="button"
                    class="px-2.5 py-1 rounded-lg border border-neutral-300 bg-white text-neutral-700 text-xs font-medium hover:bg-neutral-50 cursor-pointer press"
                    @click="openModeration(review, 'hide')"
                  >
                    Hide Comment
                  </button>
                </template>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="5"
              :loading="searching || (loading && !loaded)"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:star'"
              :title="
                searching || (loading && !loaded)
                  ? 'Loading reviews…'
                  : hasActiveFilters
                    ? 'No matching reviews'
                    : 'No reviews yet'
              "
              :description="
                searching || (loading && !loaded)
                  ? undefined
                  : hasActiveFilters
                    ? 'Change the filters to see other reviews.'
                    : 'Reviews appear once riders and drivers rate a trip.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredReviews.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="reviews.length"
        noun="reviews"
        @load-more="loadMore()"
      />
    </div>

    <ConfirmDialog
      v-model:open="dialogOpen"
      v-model:reason="moderationReason"
      :submitting="submitting"
      :close-on-confirm="false"
      :title="
        pendingAction === 'hide'
          ? `Hide Comment · ${targetReview?.id ?? ''}`
          : `Restore Comment · ${targetReview?.id ?? ''}`
      "
      :description="
        pendingAction === 'hide'
          ? 'The driver will no longer see this comment. The star rating still counts.'
          : 'The driver will see this comment again.'
      "
      :confirm-label="pendingAction === 'hide' ? 'Hide Comment' : 'Restore'"
      :submitting-label="pendingAction === 'hide' ? 'Hiding…' : 'Restoring…'"
      :tone="pendingAction === 'hide' ? 'rose' : 'neutral'"
      :require-reason="pendingAction === 'hide'"
      reason-label="Reason"
      reason-placeholder="e.g., Insulting language."
      @confirm="confirmModeration"
    />
  </div>
</template>
