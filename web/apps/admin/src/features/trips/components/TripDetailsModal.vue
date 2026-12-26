<script setup lang="ts">
import { computed } from 'vue'
import { Icon } from '@iconify/vue'
import { tripStatusTone, useTripTimeline } from '@/features/trips/composables/use-trips'
import {
  cancellationResponsibilityLabel,
  formatKilometres,
  formatMinutes,
  humanize,
} from '@/features/trips/domain/trip-records'
import type { TripRecord } from '@/features/trips/types'
import {
  FloatingToast,
  ModalDialog,
  RouteTimeline,
  StatusBadge,
  formatCentavos,
  formatTimestamp,
  useClipboardCopy,
} from '@/shared'

const props = defineProps<{
  trip: TripRecord | null
}>()

const rideId = computed(() => props.trip?.rideId ?? null)
const {
  timeline,
  loading: timelineLoading,
  error: timelineError,
  reload: reloadTimeline,
} = useTripTimeline(rideId)

const emit = defineEmits<{
  (e: 'close'): void
}>()

const {
  copied,
  toastMessage: copyToastMessage,
  copy: copyBookingId,
  clear,
} = useClipboardCopy('Copied Booking ID')

function handleOpenUpdate(open: boolean) {
  if (!open) {
    clear()
    emit('close')
  }
}
</script>

<template>
  <ModalDialog
    :open="Boolean(trip)"
    title="Trip Details"
    size="lg"
    close-label="Close"
    @update:open="handleOpenUpdate"
  >
    <template v-if="trip" #header-meta>
      <StatusBadge
        v-if="trip.status !== 'Completed'"
        :label="trip.status"
        :tone="tripStatusTone(trip.status)"
      />
    </template>

    <template v-if="trip" #subtitle>
      <div class="flex items-center justify-between gap-3 text-xs text-neutral-500">
        <span class="font-mono tabular-nums">Booking ID: {{ trip.id }}</span>
        <button
          type="button"
          title="Copy Booking ID"
          aria-label="Copy Booking ID"
          class="inline-flex items-center justify-center size-6 rounded-md text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer shrink-0"
          @click="copyBookingId(trip.id)"
        >
          <Icon
            :icon="copied ? 'lucide:check' : 'lucide:copy'"
            class="h-3.5 w-3.5"
            :class="copied ? 'text-emerald-600' : ''"
            aria-hidden="true"
          />
        </button>
      </div>
    </template>

    <div v-if="trip" class="space-y-4 text-xs">
      <div class="p-3.5 bg-neutral-50 rounded-lg">
        <RouteTimeline :pickup="trip.pickup" :dropoff="trip.dropoff" />
      </div>

      <div class="grid grid-cols-1 sm:grid-cols-2 gap-3.5">
        <div>
          <div class="text-neutral-500">Passenger</div>
          <div class="font-semibold text-neutral-900 mt-0.5">{{ trip.rider }}</div>
          <div class="text-neutral-500 tabular-nums">{{ trip.riderPhone }}</div>
        </div>
        <div>
          <div class="text-neutral-500">Assigned Driver</div>
          <div class="font-semibold text-neutral-900 mt-0.5">
            {{ trip.driver ?? 'Unassigned' }}
          </div>
          <div class="flex flex-wrap items-center gap-x-2 text-neutral-500">
            <span class="font-mono">{{ trip.plateNumber ?? 'Pending' }}</span>
            <span v-if="trip.driverPhone" class="tabular-nums">{{ trip.driverPhone }}</span>
          </div>
        </div>
        <div>
          <div class="text-neutral-500">Vehicle</div>
          <div class="font-medium text-neutral-900 mt-0.5">{{ trip.vehicleModel }}</div>
          <div class="text-[11px] text-neutral-500">
            Requested {{ formatTimestamp(trip.requestedAt) }}
          </div>
        </div>
        <div>
          <div class="text-neutral-500">Distance / Duration</div>
          <div
            class="flex flex-wrap items-center gap-x-2 font-semibold text-neutral-900 mt-0.5 tabular-nums"
          >
            <span>{{ formatKilometres(trip.distanceKm) }}</span>
            <span>{{ formatMinutes(trip.durationMinutes) }}</span>
          </div>
        </div>
        <div>
          <div class="text-neutral-500">Trip Fare</div>
          <div class="font-semibold text-sm text-neutral-900 mt-0.5 tabular-nums">
            {{ formatCentavos(trip.fareCentavos) }}
          </div>
          <div class="text-[11px] text-neutral-500">
            {{
              trip.status === 'Cancelled'
                ? 'Quoted fare (not collected)'
                : `Paid by ${trip.paymentMethod}`
            }}
          </div>
        </div>
        <div>
          <div class="text-neutral-500">Stage</div>
          <div class="font-medium text-neutral-900 mt-0.5">{{ trip.stage }}</div>
          <div v-if="trip.completedAt" class="text-[11px] text-neutral-500">
            {{ trip.status === 'Cancelled' ? 'Cancelled' : 'Completed' }}
            {{ formatTimestamp(trip.completedAt) }}
          </div>
        </div>
      </div>

      <div v-if="trip.cancellation" class="p-3 bg-rose-50 text-rose-900 rounded-lg space-y-1">
        <div class="font-semibold">
          Cancelled by
          {{
            trip.cancellation.cancelledBy === 'passenger'
              ? 'rider'
              : trip.cancellation.cancelledBy || 'system'
          }}: {{ humanize(trip.cancellation.reason) || 'No reason given' }}
        </div>
        <div>
          Responsibility:
          {{ cancellationResponsibilityLabel(trip.cancellation.responsibility) || 'Not set' }}
        </div>
        <div v-if="trip.cancellation.details">“{{ trip.cancellation.details }}”</div>
        <div
          v-if="trip.cancellation.review"
          class="mt-1.5 pt-1.5 border-t border-rose-200/70 text-rose-950 space-y-0.5"
        >
          <div class="font-medium">Review note: {{ trip.cancellation.review.note }}</div>
          <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-rose-900/80">
            <span>{{ trip.cancellation.review.reviewerName || 'Admin' }}</span>
            <span>{{ formatTimestamp(trip.cancellation.review.reviewedAt) }}</span>
          </div>
        </div>
      </div>

      <section aria-labelledby="trip-timeline-heading" class="space-y-2">
        <h3 id="trip-timeline-heading" class="font-semibold text-neutral-900">Timeline</h3>
        <p v-if="timelineLoading && timeline.length === 0" class="text-neutral-500">
          Loading timeline…
        </p>
        <div
          v-else-if="timelineError"
          role="alert"
          class="flex items-center justify-between gap-2 p-2.5 rounded-lg bg-rose-50 text-rose-800"
        >
          <span>{{ timelineError }}</span>
          <button
            type="button"
            class="h-7 px-2.5 rounded-md bg-white border border-rose-200 hover:bg-rose-100 text-[11px] font-medium text-rose-800 cursor-pointer press shrink-0"
            @click="reloadTimeline()"
          >
            Try again
          </button>
        </div>
        <p v-else-if="timeline.length === 0" class="text-neutral-500">No changes recorded yet.</p>
        <ol v-else class="ps-3 border-s border-neutral-200 space-y-2">
          <li v-for="entry in timeline" :key="entry.id">
            <div class="font-medium text-neutral-900">{{ entry.label }}</div>
            <div v-if="entry.detail" class="text-neutral-700">{{ entry.detail }}</div>
            <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
              <span>{{ entry.actor }}</span>
              <span>{{ formatTimestamp(entry.at) }}</span>
            </div>
          </li>
        </ol>
      </section>
    </div>

    <template #footer>
      <RouterLink
        :to="
          trip?.status === 'Cancelled' ? '/trips/cancellations-disputes' : '/payments/settlements'
        "
        class="h-8 px-3 inline-flex items-center rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-neutral-700 text-xs font-medium transition-colors press"
        @click="handleOpenUpdate(false)"
      >
        {{ trip?.status === 'Cancelled' ? 'Disputes' : 'Settlements' }}
      </RouterLink>
      <button
        type="button"
        class="h-8 px-4 rounded-lg bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 cursor-pointer press"
        @click="handleOpenUpdate(false)"
      >
        Close
      </button>
    </template>
  </ModalDialog>

  <FloatingToast :message="copyToastMessage" />
</template>
