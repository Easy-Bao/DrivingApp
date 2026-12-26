<script setup lang="ts">
import { MotionConfig } from 'motion-v'
import { RollingCounter } from '@/shared'
import type {
  BookingSlice,
  BookingSliceKey,
  StatusMetric,
  StatusOutcomeKey,
} from '@/features/dashboard/types'

defineProps<{
  totalTrips: number
  bookingMix: readonly BookingSlice[]
  statusMix: readonly StatusMetric[]
}>()

const BOOKING_STYLES: Record<BookingSliceKey, string> = {
  broadcast: 'bg-neutral-900',
  targeted: 'bg-emerald-600',
}

const STATUS_BAR_CLASSES: Record<StatusOutcomeKey, string> = {
  completed: 'bg-emerald-600',
  in_progress: 'bg-neutral-900',
  dispatching: 'bg-amber-500',
  cancelled: 'bg-rose-500',
}
</script>

<template>
  <section class="surface-card p-5 flex flex-col justify-between gap-5">
    <MotionConfig reducedMotion="user">
      <div class="space-y-4">
        <div class="flex items-baseline justify-between gap-2">
          <h2 class="font-semibold text-sm text-neutral-900">Dispatch Breakdown</h2>
          <span class="inline-flex items-baseline gap-1 text-xs text-neutral-500 tabular-nums">
            <RollingCounter :value="totalTrips.toLocaleString()" :stagger="0.024" />
            <span>trips</span>
          </span>
        </div>

        <div class="space-y-3 text-xs">
          <div
            v-for="mode in bookingMix"
            :key="mode.label"
            class="flex items-center justify-between gap-3"
          >
            <div class="flex items-center gap-2 min-w-0">
              <span class="size-2 shrink-0" :class="BOOKING_STYLES[mode.key]" aria-hidden="true" />
              <span class="text-neutral-800 font-medium truncate">{{ mode.label }}</span>
            </div>
            <div class="flex items-center gap-3 shrink-0 tabular-nums">
              <RollingCounter
                class="text-neutral-500"
                :value="mode.count.toLocaleString()"
                :stagger="0.024"
              />
              <span class="w-10 text-end text-neutral-900 font-semibold">
                <RollingCounter :value="`${mode.percent}%`" :stagger="0.024" />
              </span>
            </div>
          </div>
        </div>
      </div>

      <div class="border-t border-neutral-100 pt-4 space-y-3">
        <div class="text-xs font-semibold text-neutral-900">Outcomes</div>

        <div class="grid grid-cols-2 gap-x-6 gap-y-2 text-xs">
          <div
            v-for="item in statusMix"
            :key="item.label"
            class="flex items-center justify-between gap-2"
          >
            <span class="text-neutral-600 flex items-center gap-2 min-w-0">
              <span
                class="size-2 shrink-0"
                :class="STATUS_BAR_CLASSES[item.key]"
                aria-hidden="true"
              />
              <span class="truncate">{{ item.label }}</span>
            </span>
            <span class="font-semibold text-neutral-900 tabular-nums">
              <RollingCounter :value="item.share" :stagger="0.024" />
            </span>
          </div>
        </div>
      </div>
    </MotionConfig>
  </section>
</template>
