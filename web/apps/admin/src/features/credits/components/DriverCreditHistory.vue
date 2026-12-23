<script setup lang="ts">
import { LoadErrorBanner, LoadMoreFooter, StatusBadge, formatTimestamp } from '@/shared'
import { useDriverCredits } from '@/features/credits/composables/use-driver-credits'
import { formatCreditChange } from '@/features/credits/domain/credit-entries'
import { formatCredits } from '@/features/credits/domain/top-up-records'

const props = defineProps<{ driverId: number }>()

const {
  summary,
  entries,
  loaded,
  loading,
  error,
  refresh,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
} = useDriverCredits(props.driverId)
</script>

<template>
  <section class="space-y-3 text-xs" aria-labelledby="driver-credits-heading">
    <div class="flex flex-wrap items-center justify-between gap-2">
      <h3 id="driver-credits-heading" class="text-sm font-semibold text-neutral-900">Credits</h3>
      <div v-if="summary" class="flex items-center gap-2">
        <span class="font-mono font-bold tabular-nums text-neutral-900">
          {{ formatCredits(summary.balance) }}
        </span>
        <StatusBadge
          :label="summary.can_take_bookings ? 'Can take bookings' : 'Too low to take bookings'"
          :tone="summary.can_take_bookings ? 'success' : 'warning'"
        />
      </div>
    </div>

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <p v-if="!loaded && !error" class="text-neutral-500" aria-live="polite">Loading credits…</p>
    <p v-else-if="loaded && entries.length === 0" class="text-neutral-500">
      No credit activity yet.
    </p>

    <ul
      v-if="entries.length > 0"
      tabindex="0"
      class="max-h-[min(15rem,34dvh)] overflow-y-auto divide-y divide-neutral-100 border border-neutral-200 rounded-lg"
      aria-label="Credit history, newest first"
    >
      <li
        v-for="entry in entries"
        :key="entry.id"
        class="flex items-baseline justify-between gap-3 px-3 py-1.5"
      >
        <div class="min-w-0">
          <div class="font-semibold text-neutral-900">{{ entry.label }}</div>
          <div class="text-neutral-500">
            {{ formatTimestamp(entry.createdAt) }}
            <span v-if="entry.reference" class="font-mono"> · {{ entry.reference }}</span>
          </div>
        </div>
        <div class="shrink-0 text-end tabular-nums font-mono">
          <div
            class="font-semibold"
            :class="entry.amount < 0 ? 'text-rose-700' : 'text-emerald-700'"
          >
            {{ formatCreditChange(entry.amount) }}
          </div>
          <div class="text-neutral-500">
            Balance {{ entry.balanceAfter.toLocaleString('en-PH') }}
          </div>
        </div>
      </li>
    </ul>

    <LoadMoreFooter
      v-if="entries.length > 0"
      :can-load-more="canLoadMore"
      :loading="loadingMore"
      :error="loadMoreError"
      :shown-count="entries.length"
      noun="entries"
      @load-more="loadMore()"
    />
  </section>
</template>
