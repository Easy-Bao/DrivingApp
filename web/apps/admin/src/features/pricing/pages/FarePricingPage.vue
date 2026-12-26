<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import {
  ConfirmDialog,
  formatBpsAsPercent,
  formatCentavos,
  formatTimestamp,
  LoadErrorBanner,
  PageHeader,
  ToastBanner,
  useToast,
} from '@/shared'
import {
  commissionCentavos,
  estimateFareCentavos,
  formatDurationSeconds,
  parseFareForm,
  sameFareValues,
  toFareForm,
  usePricing,
  validateFareFields,
  type FareFieldErrors,
  type FareForm,
  type FareValues,
} from '@/features/pricing'

type FareField = {
  key: keyof FareForm
  label: string
  hint: string
  unit: string
  step: string
}

const FARE_FIELDS: readonly FareField[] = [
  {
    key: 'baseFarePhp',
    label: 'Base Fare',
    hint: 'Charged on every trip.',
    unit: '₱',
    step: '0.01',
  },
  {
    key: 'baseDistanceKm',
    label: 'Included Distance',
    hint: 'Kilometers covered by the base fare.',
    unit: 'km',
    step: '0.1',
  },
  {
    key: 'perKilometerPhp',
    label: 'Per Kilometer',
    hint: 'Added for each started kilometer after the included distance.',
    unit: '₱',
    step: '0.01',
  },
  {
    key: 'perMinutePhp',
    label: 'Per Minute',
    hint: 'Added for each minute of the trip. Use 0 to turn it off.',
    unit: '₱',
    step: '0.01',
  },
  {
    key: 'airportSurchargePhp',
    label: 'Airport Pickup Surcharge',
    hint: 'Added when the pickup is near the airport.',
    unit: '₱',
    step: '0.01',
  },
  {
    key: 'discountPhp',
    label: 'Student, Senior and PWD Discount',
    hint: 'Taken off the fare for eligible riders.',
    unit: '₱',
    step: '0.01',
  },
  {
    key: 'commissionPercent',
    label: 'Platform Commission',
    hint: 'Share of each fare kept by the platform.',
    unit: '%',
    step: '0.01',
  },
]

const SAMPLE_TRIP = { distanceKm: 3, durationMinutes: 10 }

const { snapshot, loading, error, refresh, save } = usePricing()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const form = ref<FareForm | null>(null)
const confirmOpen = ref(false)
const saving = ref(false)

const current = computed(() => snapshot.value?.pricing ?? null)
const timings = computed(() => snapshot.value?.timings ?? null)
const fieldErrors = computed<FareFieldErrors>(() =>
  form.value ? validateFareFields(form.value) : {},
)
const hasFieldErrors = computed(() => Object.keys(fieldErrors.value).length > 0)
const parsed = computed(() => (form.value ? parseFareForm(form.value) : null))
const draftValues = computed<FareValues | null>(() =>
  parsed.value && parsed.value.ok ? parsed.value.values : null,
)
const dirty = computed(() => {
  if (!current.value || !form.value) return false
  if (!draftValues.value) return true
  return !sameFareValues(draftValues.value, current.value)
})
const canSave = computed(() => dirty.value && draftValues.value !== null && !saving.value)

const previewValues = computed<FareValues | null>(() => draftValues.value ?? current.value)
const sampleFare = computed(() =>
  previewValues.value ? estimateFareCentavos(previewValues.value, SAMPLE_TRIP) : 0,
)
const sampleCommission = computed(() =>
  previewValues.value ? commissionCentavos(sampleFare.value, previewValues.value.commissionBps) : 0,
)

const lastChange = computed(() => {
  if (!current.value) return ''
  if (!current.value.customized) return 'Using the default prices.'
  const timestamp = formatTimestamp(current.value.updatedAt)
  if (current.value.updatedByName) {
    return timestamp
      ? `Last changed by ${current.value.updatedByName} on ${timestamp}`
      : `Last changed by ${current.value.updatedByName}`
  }
  return timestamp ? `Last changed on ${timestamp}` : ''
})

function fieldTooltip(field: FareField): string {
  if (field.key === 'airportSurchargePhp' && current.value) {
    return `${field.hint} Pickup zone: ${Math.round(current.value.airportZone.radiusMeters)} m around ${current.value.airportZone.latitude.toFixed(4)}, ${current.value.airportZone.longitude.toFixed(4)}.`
  }
  return field.hint
}

watch(
  current,
  (next, previous) => {
    if (!next) return
    if (!form.value || !previous || !dirty.value) form.value = toFareForm(next)
  },
  { immediate: true },
)

function resetForm() {
  if (current.value) form.value = toFareForm(current.value)
}

function requestSave() {
  if (hasFieldErrors.value) {
    const firstKey = Object.keys(fieldErrors.value)[0]
    if (firstKey && typeof document !== 'undefined') {
      document.getElementById(`pricing-${firstKey}`)?.focus()
    }
    return
  }
  if (canSave.value) confirmOpen.value = true
}

async function confirmSave() {
  const values = draftValues.value
  if (!values || saving.value) return
  saving.value = true
  try {
    const result = await save(values)
    confirmOpen.value = false
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    if (current.value) form.value = toFareForm(current.value)
    showToast('Prices saved. New trips use them now.')
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Pricing" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div
      v-if="!current && loading"
      role="status"
      class="surface-card p-5 space-y-4"
      aria-busy="true"
    >
      <span class="sr-only">Loading pricing…</span>
      <div class="h-4 w-40 rounded bg-neutral-100" aria-hidden="true" />
      <div class="grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-4" aria-hidden="true">
        <div v-for="item in 6" :key="item" class="space-y-2">
          <div class="h-3 w-24 rounded bg-neutral-100" />
          <div class="h-9 w-full rounded-lg bg-neutral-100" />
        </div>
      </div>
    </div>

    <template v-if="current && form">
      <form
        novalidate
        class="surface-card"
        aria-labelledby="fare-heading"
        @submit.prevent="requestSave"
      >
        <div
          class="px-5 py-4 border-b border-neutral-100 flex flex-wrap items-baseline justify-between gap-2"
        >
          <h2 id="fare-heading" class="text-sm font-semibold text-neutral-900">
            Fares &amp; Commission
          </h2>
          <p v-if="lastChange" class="text-xs text-neutral-500">{{ lastChange }}</p>
        </div>

        <div class="p-5 grid grid-cols-1 md:grid-cols-2 xl:grid-cols-3 gap-x-6 gap-y-4 text-xs">
          <div v-for="field in FARE_FIELDS" :key="field.key">
            <label
              :for="`pricing-${field.key}`"
              :title="fieldTooltip(field)"
              class="block text-neutral-700 font-medium mb-1.5"
            >
              {{ field.label }}
            </label>
            <div class="flex items-center gap-2">
              <span v-if="field.unit === '₱'" class="text-neutral-500">₱</span>
              <input
                :id="`pricing-${field.key}`"
                v-model.number="form[field.key]"
                type="number"
                min="0"
                :step="field.step"
                :disabled="saving"
                inputmode="decimal"
                :title="fieldTooltip(field)"
                :aria-invalid="Boolean(fieldErrors[field.key]) || undefined"
                :aria-describedby="
                  fieldErrors[field.key] ? `pricing-${field.key}-error` : undefined
                "
                class="w-full h-9 px-3 bg-white border rounded-lg text-neutral-900 tabular-nums focus:outline-none focus:ring-1 disabled:bg-neutral-100 disabled:text-neutral-500 disabled:cursor-not-allowed transition-colors"
                :class="
                  fieldErrors[field.key]
                    ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                    : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
                "
              />
              <span v-if="field.unit !== '₱'" class="text-neutral-500">
                {{ field.unit }}
              </span>
            </div>
            <p
              v-if="fieldErrors[field.key]"
              :id="`pricing-${field.key}-error`"
              role="alert"
              class="mt-1 text-[11px] font-medium text-rose-700"
            >
              {{ fieldErrors[field.key] }}
            </p>
          </div>
        </div>

        <div class="px-5 pb-5">
          <div
            class="px-3.5 py-2.5 bg-neutral-50 rounded-lg text-xs text-neutral-700"
            aria-live="polite"
          >
            A {{ SAMPLE_TRIP.distanceKm }} km, {{ SAMPLE_TRIP.durationMinutes }} minute trip costs
            <span class="font-semibold tabular-nums text-neutral-950">{{
              formatCentavos(sampleFare)
            }}</span
            >, of which
            <span class="font-semibold tabular-nums text-neutral-950">{{
              formatCentavos(sampleCommission)
            }}</span>
            is commission.
          </div>
        </div>

        <div
          class="px-5 py-3.5 border-t border-neutral-100 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
        >
          <p
            class="text-xs"
            :class="hasFieldErrors ? 'text-rose-700' : 'text-neutral-500'"
            role="status"
          >
            {{
              hasFieldErrors
                ? 'Fix the highlighted fields before saving.'
                : dirty
                  ? 'You have unsaved changes.'
                  : 'No changes.'
            }}
          </p>
          <div class="flex items-center gap-2">
            <button
              type="button"
              class="h-8 px-3 border border-neutral-200 bg-white text-xs font-medium text-neutral-700 hover:bg-neutral-50 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
              :disabled="!dirty || saving"
              @click="resetForm"
            >
              Undo Changes
            </button>
            <button
              type="submit"
              class="h-8 px-4 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
              :disabled="!canSave"
            >
              {{ saving ? 'Saving…' : 'Save Prices' }}
            </button>
          </div>
        </div>
      </form>

      <section
        v-if="timings"
        class="surface-card p-5 space-y-3 text-xs"
        aria-labelledby="timings-heading"
      >
        <h2 id="timings-heading" class="text-sm font-semibold text-neutral-900">Ride Timings</h2>
        <dl class="detail-grid">
          <div>
            <dt class="text-neutral-500">Bidding Window</dt>
            <dd class="font-semibold text-neutral-900 tabular-nums mt-0.5">
              {{ formatDurationSeconds(timings.bidSessionSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Rider Wait at Pickup</dt>
            <dd class="font-semibold text-neutral-900 tabular-nums mt-0.5">
              {{ formatDurationSeconds(timings.passengerWaitSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Driver Location Expires After</dt>
            <dd class="font-semibold text-neutral-900 tabular-nums mt-0.5">
              {{ formatDurationSeconds(timings.driverLocationMaxAgeSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Arrival Radius</dt>
            <dd class="font-semibold text-neutral-900 tabular-nums mt-0.5">
              {{ Math.round(timings.arrivalRadiusMeters) }} m
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Report Time Zone</dt>
            <dd class="font-mono text-neutral-800 mt-0.5">{{ timings.reportingTimezone }}</dd>
          </div>
        </dl>
      </section>
    </template>

    <ConfirmDialog
      v-model:open="confirmOpen"
      :submitting="saving"
      :close-on-confirm="false"
      title="Save New Prices"
      :description="
        draftValues
          ? `New trips will use a ${formatCentavos(draftValues.baseFareCentavos)} base fare and ${formatBpsAsPercent(draftValues.commissionBps)} commission right away.`
          : ''
      "
      confirm-label="Save Prices"
      submitting-label="Saving…"
      tone="amber"
      @confirm="confirmSave"
    />
  </div>
</template>
