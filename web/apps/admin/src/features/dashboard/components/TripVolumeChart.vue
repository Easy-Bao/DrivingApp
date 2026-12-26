<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { MotionConfig, motion } from 'motion-v'
import {
  buildBarSlots,
  buildFlatBaselinePath,
  buildGridTicks,
  buildTrendPath,
  computeNiceMaxValue,
  findPeakBucketIndex,
} from '@/features/dashboard/domain/chart-geometry'
import type { ChartMetric, VolumeBucket } from '@/features/dashboard/types'
import { RollingCounter, SegmentedToggle, formatPhp } from '@/shared'

const props = defineProps<{
  series: readonly VolumeBucket[]
  totalTrips: number
  completedTrips: number
  totalRevenuePhp: number
}>()

const activeMetric = ref<ChartMetric>('trips')
const hoveredIndex = ref<number | null>(null)
const pinnedIndex = ref<number | null>(null)

const metricOptions = [
  { label: 'Trips', value: 'trips' },
  { label: 'Trip Fare', value: 'revenue' },
] as const

watch(
  () => props.series,
  () => {
    hoveredIndex.value = null
    pinnedIndex.value = null
  },
)

const peakIndex = computed(() => findPeakBucketIndex(props.series, activeMetric.value))
const activeSelectionIndex = computed(() => hoveredIndex.value ?? pinnedIndex.value)
const hasActivity = computed(() =>
  props.series.some((bucket) => bucket.trips > 0 || bucket.revenuePhp > 0),
)
const highlightedIndex = computed(
  () => activeSelectionIndex.value ?? (hasActivity.value ? peakIndex.value : -1),
)
const highlightedBucket = computed(() => props.series[highlightedIndex.value] ?? null)

function togglePinnedBucket(index: number) {
  pinnedIndex.value = pinnedIndex.value === index ? null : index
}

function getBucketAriaLabel(index: number): string {
  const bucket = props.series[index]
  if (!bucket) return ''
  return `${bucket.label}: ${bucket.trips.toLocaleString()} trips, ${formatPhp(bucket.revenuePhp)}`
}

const averageTripFare = computed(() =>
  props.completedTrips > 0 ? props.totalRevenuePhp / props.completedTrips : 0,
)

const seriesKey = computed(() => props.series.map((bucket) => bucket.label).join('|'))

const chartHeight = 190
const chartWidth = 600
const padLeft = 52
const padRight = 16
const padTop = 16
const padBottom = 26
const plotWidth = chartWidth - padLeft - padRight
const plotHeight = chartHeight - padTop - padBottom
const baselineY = padTop + plotHeight

const maxValue = computed(() => computeNiceMaxValue(props.series, activeMetric.value))

const gridTicks = computed(() =>
  buildGridTicks(maxValue.value, activeMetric.value, padTop, plotHeight),
)

const styledBarSlots = computed(() => {
  const isTrips = activeMetric.value === 'trips'
  const slots = buildBarSlots(
    props.series,
    activeMetric.value,
    highlightedIndex.value,
    maxValue.value,
    { padLeft, padTop, plotWidth, plotHeight },
  )

  return slots.map((slot) => ({
    ...slot,
    barFill: slot.isHighlighted
      ? isTrips
        ? '#0f172a'
        : '#1f7a53'
      : isTrips
        ? '#cbd5e1'
        : '#c7ded4',
    dotFill: slot.isHighlighted && !isTrips ? '#0f172a' : '#1f7a53',
  }))
})

const trendPathD = computed(() => buildTrendPath(styledBarSlots.value))
const flatBaselinePathD = computed(() => buildFlatBaselinePath(styledBarSlots.value, baselineY))
const trendStrokeColor = computed(() => (activeMetric.value === 'trips' ? '#1f7a53' : '#0f172a'))
</script>

<template>
  <section class="surface-card p-5 flex flex-col gap-4">
    <MotionConfig reducedMotion="user">
      <div class="flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3">
        <div>
          <h2 class="font-semibold text-sm text-neutral-900">Trip Volume &amp; Fares</h2>
          <div
            class="flex flex-wrap items-center gap-x-4 gap-y-0.5 text-xs text-neutral-500 mt-1 tabular-nums"
          >
            <span class="inline-flex items-baseline gap-1">
              <RollingCounter :value="totalTrips.toLocaleString()" :stagger="0.024" />
              <span>trips</span>
            </span>
            <RollingCounter :value="formatPhp(totalRevenuePhp)" :stagger="0.024" />
            <span class="inline-flex items-baseline gap-1">
              <span>Avg</span>
              <RollingCounter :value="formatPhp(averageTripFare)" :stagger="0.024" />
            </span>
          </div>
        </div>

        <SegmentedToggle
          v-model="activeMetric"
          aria-label="Chart metric"
          :options="metricOptions"
        />
      </div>

      <motion.div
        v-if="highlightedBucket"
        :key="`${seriesKey}-${highlightedBucket.label}-${activeMetric}`"
        :initial="{ opacity: 0.65, y: 2 }"
        :animate="{ opacity: 1, y: 0 }"
        :transition="{ duration: 0.16, ease: [0.23, 1, 0.32, 1] }"
        class="flex flex-wrap items-center justify-between gap-2 px-3 py-2 bg-neutral-50 text-xs tabular-nums rounded-lg"
      >
        <span class="font-medium text-neutral-900">
          {{ activeSelectionIndex !== null ? 'Selected' : 'Peak Window' }}:
          {{ highlightedBucket.label }}
        </span>
        <div class="flex items-center gap-4">
          <span
            class="font-medium"
            :class="activeMetric === 'trips' ? 'text-neutral-950' : 'text-neutral-500'"
          >
            {{ highlightedBucket.trips.toLocaleString() }} trips
          </span>
          <span
            class="font-medium"
            :class="activeMetric === 'revenue' ? 'text-emerald-700' : 'text-neutral-600'"
          >
            {{ formatPhp(highlightedBucket.revenuePhp) }}
          </span>
        </div>
      </motion.div>

      <div class="w-full overflow-x-auto">
        <svg
          :viewBox="`0 0 ${chartWidth} ${chartHeight}`"
          class="w-full min-w-[380px] h-48 select-none"
          role="group"
          aria-label="Trip volume and fares chart"
        >
          <g v-for="tick in gridTicks" :key="tick.index">
            <line
              :x1="padLeft"
              :x2="chartWidth - padRight"
              :y1="tick.y"
              :y2="tick.y"
              stroke="#f1f5f9"
              stroke-width="1"
            />
            <motion.text
              :key="`tick-${seriesKey}-${activeMetric}-${tick.index}`"
              :x="padLeft - 8"
              :y="tick.y + 3"
              text-anchor="end"
              fill="#5a697d"
              font-size="10"
              font-family="inherit"
              :initial="{ opacity: 0.25 }"
              :animate="{ opacity: 1 }"
              :transition="{ duration: 0.2 }"
            >
              {{ tick.label }}
            </motion.text>
          </g>

          <motion.path
            v-if="styledBarSlots.length > 1"
            :key="`trend-${seriesKey}`"
            :initial="{ d: flatBaselinePathD, opacity: 0 }"
            :animate="{ d: trendPathD, opacity: 1, stroke: trendStrokeColor }"
            :transition="{
              d: { duration: 0.42, ease: [0.23, 1, 0.32, 1] },
              opacity: { duration: 0.25 },
              stroke: { duration: 0.2 },
            }"
            fill="none"
            stroke-width="1.5"
          />

          <g
            v-for="slot in styledBarSlots"
            :key="`${seriesKey}-${slot.label}`"
            role="button"
            tabindex="0"
            :aria-pressed="pinnedIndex === slot.index"
            :aria-label="getBucketAriaLabel(slot.index)"
            class="cursor-pointer"
            @mouseenter="hoveredIndex = slot.index"
            @mouseleave="hoveredIndex = null"
            @focus="hoveredIndex = slot.index"
            @blur="hoveredIndex = null"
            @click="togglePinnedBucket(slot.index)"
            @keydown.enter.prevent="togglePinnedBucket(slot.index)"
            @keydown.space.prevent="togglePinnedBucket(slot.index)"
          >
            <motion.rect
              :key="`bar-${seriesKey}-${slot.label}`"
              data-chart-bar
              :x="slot.x"
              :y="padTop"
              :width="slot.barWidth"
              :height="plotHeight"
              :style="{ originY: 1 }"
              :initial="{ scaleY: 0, opacity: 0.2 }"
              :animate="{ scaleY: slot.scaleY, opacity: 1, fill: slot.barFill }"
              :transition="{
                scaleY: { duration: 0.42, delay: slot.index * 0.025, ease: [0.23, 1, 0.32, 1] },
                opacity: { duration: 0.25, delay: slot.index * 0.025 },
                fill: { duration: 0.18 },
              }"
            />
            <motion.rect
              :key="`mark-${seriesKey}-${slot.label}`"
              data-chart-point
              :x="slot.centerX - 2.5"
              width="5"
              height="5"
              :initial="{ y: baselineY - 2.5, opacity: 0 }"
              :animate="{ y: slot.y - 2.5, opacity: 1, fill: slot.dotFill }"
              :transition="{
                y: { duration: 0.42, delay: slot.index * 0.025, ease: [0.23, 1, 0.32, 1] },
                opacity: { duration: 0.25, delay: slot.index * 0.025 },
                fill: { duration: 0.18 },
              }"
            />
            <text
              :x="slot.centerX"
              :y="chartHeight - 6"
              text-anchor="middle"
              :fill="slot.isHighlighted ? '#0f172a' : '#5a697d'"
              font-weight="500"
              font-size="10"
            >
              {{ slot.label }}
            </text>
          </g>
        </svg>
      </div>
    </MotionConfig>
  </section>
</template>
