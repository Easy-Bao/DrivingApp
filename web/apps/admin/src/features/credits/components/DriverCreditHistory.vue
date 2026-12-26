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
        <span class="font-semibold tabular-nums text-neutral-900">
          {{ formatCredits(summary.balance) }}
        </span>
        <StatusBadge
          v-if="!summary.can_take_bookings"
          label="Too low to take bookings"
          tone="warning"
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
      class="max-h-[min(15rem,34dvh)] overflow-y-auto divide-y divide-neutral-100 rounded-lg bg-neutral-50/70"
      aria-label="Credit history, newest first"
    >
      <li
        v-for="entry in entries"
        :key="entry.id"
        class="flex items-baseline justify-between gap-3 px-3 py-2"
      >
        <div class="min-w-0">
          <div class="font-medium text-neutral-900">{{ entry.label }}</div>
          <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
            <span>{{ formatTimestamp(entry.createdAt) }}</span>
            <span v-if="entry.reference" class="font-mono">{{ entry.reference }}</span>
          </div>
        </div>
        <div class="shrink-0 text-end tabular-nums">
          <div
            class="font-semibold"
            :class="entry.amount < 0 ? 'text-rose-700' : 'text-emerald-700'"
          >
            {{ formatCreditChange(entry.amount) }}
          </div>
          <div class="text-[11px] text-neutral-500">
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
