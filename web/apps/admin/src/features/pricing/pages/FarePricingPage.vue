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
const parsed = computed(() => (form.value ? parseFareForm(form.value) : null))
const formError = computed(() => (parsed.value && !parsed.value.ok ? parsed.value.error : null))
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
  const parts = [formatTimestamp(current.value.updatedAt)]
  if (current.value.updatedByName) parts.unshift(current.value.updatedByName)
  return `Last changed by ${parts.join(' · ')}`
})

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
  <div class="space-y-6">
    <PageHeader
      title="Pricing"
      description="Fares and commission for new trips. Saved changes apply right away; trips already accepted keep their price."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div
      v-if="!current && loading"
      role="status"
      class="bg-white border border-neutral-200 p-8 text-center text-xs text-neutral-500 rounded-xl shadow-card"
      aria-busy="true"
    >
      Loading pricing…
    </div>

    <template v-if="current && form">
      <form
        class="bg-white border border-neutral-200 rounded-xl shadow-card"
        aria-labelledby="fare-heading"
        @submit.prevent="requestSave"
      >
        <div
          class="p-5 border-b border-neutral-100 flex flex-wrap items-start justify-between gap-2"
        >
          <div>
            <h2 id="fare-heading" class="text-sm font-semibold text-neutral-900">
              Fares &amp; Commission
            </h2>
            <p class="text-xs text-neutral-500 mt-0.5">{{ lastChange }}</p>
          </div>
        </div>

        <div class="p-5 grid grid-cols-1 md:grid-cols-2 gap-x-6 gap-y-4 text-xs">
          <div v-for="field in FARE_FIELDS" :key="field.key">
            <label :for="`pricing-${field.key}`" class="block text-neutral-700 font-medium mb-1">
              {{ field.label }}
            </label>
            <div class="flex items-center gap-2">
              <span v-if="field.unit === '₱'" class="text-neutral-500 font-mono">₱</span>
              <input
                :id="`pricing-${field.key}`"
                v-model.number="form[field.key]"
                type="number"
                min="0"
                :step="field.step"
                :disabled="saving"
                inputmode="decimal"
                :aria-describedby="`pricing-${field.key}-hint`"
                class="w-full px-3 py-1.5 bg-white border border-neutral-300 rounded-lg font-mono text-neutral-900 tabular-nums focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-100 disabled:text-neutral-500 disabled:cursor-not-allowed"
              />
              <span v-if="field.unit !== '₱'" class="text-neutral-500 font-mono">
                {{ field.unit }}
              </span>
            </div>
            <p :id="`pricing-${field.key}-hint`" class="text-[11px] text-neutral-500 mt-1">
              {{ field.hint }}
              <template v-if="field.key === 'airportSurchargePhp'">
                Pickup zone: {{ Math.round(current.airportZone.radiusMeters) }} m around
                {{ current.airportZone.latitude.toFixed(4) }},
                {{ current.airportZone.longitude.toFixed(4) }}.
              </template>
            </p>
          </div>
        </div>

        <div class="px-5 pb-5">
          <div
            class="p-3 bg-neutral-50 border border-neutral-200 rounded-lg text-xs text-neutral-700"
            aria-live="polite"
          >
            A {{ SAMPLE_TRIP.distanceKm }} km, {{ SAMPLE_TRIP.durationMinutes }} minute trip costs
            <span class="font-mono font-bold text-neutral-900">{{
              formatCentavos(sampleFare)
            }}</span
            >, of which
            <span class="font-mono font-semibold text-neutral-900">{{
              formatCentavos(sampleCommission)
            }}</span>
            is commission.
          </div>
        </div>

        <div
          class="px-5 py-4 border-t border-neutral-100 flex flex-col sm:flex-row sm:items-center sm:justify-between gap-3"
        >
          <p
            class="text-xs"
            :class="formError ? 'text-rose-700' : 'text-neutral-500'"
            :role="formError ? 'alert' : 'status'"
          >
            {{ formError ?? (dirty ? 'You have unsaved changes.' : 'No changes.') }}
          </p>
          <div class="flex items-center gap-2">
            <button
              type="button"
              class="px-3.5 py-1.5 border border-neutral-300 bg-white text-xs font-semibold text-neutral-700 hover:bg-neutral-50 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
              :disabled="!dirty || saving"
              @click="resetForm"
            >
              Undo Changes
            </button>
            <button
              type="submit"
              class="px-3.5 py-1.5 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
              :disabled="!canSave"
            >
              {{ saving ? 'Saving…' : 'Save Prices' }}
            </button>
          </div>
        </div>
      </form>

      <section
        v-if="timings"
        class="bg-white border border-neutral-200 p-5 space-y-3 rounded-xl shadow-card text-xs"
        aria-labelledby="timings-heading"
      >
        <h2 id="timings-heading" class="text-sm font-semibold text-neutral-900">Ride Timings</h2>
        <dl class="grid grid-cols-2 gap-3">
          <div>
            <dt class="text-neutral-500">Bidding Window</dt>
            <dd class="font-mono font-semibold text-neutral-900 mt-0.5">
              {{ formatDurationSeconds(timings.bidSessionSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Rider Wait at Pickup</dt>
            <dd class="font-mono font-semibold text-neutral-900 mt-0.5">
              {{ formatDurationSeconds(timings.passengerWaitSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Driver Location Expires After</dt>
            <dd class="font-mono font-semibold text-neutral-900 mt-0.5">
              {{ formatDurationSeconds(timings.driverLocationMaxAgeSeconds) }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Arrival Radius</dt>
            <dd class="font-mono font-semibold text-neutral-900 mt-0.5">
              {{ Math.round(timings.arrivalRadiusMeters) }} m
            </dd>
          </div>
          <div class="col-span-2 pt-2 border-t border-neutral-100">
            <dt class="text-neutral-500">Report Time Zone</dt>
            <dd class="font-mono text-neutral-800 mt-0.5">{{ timings.reportingTimezone }}</dd>
          </div>
        </dl>
        <p class="text-[11px] text-neutral-500">
          These values are fixed and cannot be changed here.
        </p>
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
