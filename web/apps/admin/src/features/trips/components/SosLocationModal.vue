<script setup lang="ts">
import { Icon } from '@iconify/vue'
import type { SosIncident } from '@/features/trips/types'
import { FloatingToast, ModalDialog, StatusBadge, useClipboardCopy } from '@/shared'

defineProps<{
  incident: SosIncident | null
}>()

const emit = defineEmits<{
  (e: 'close'): void
}>()

const {
  copied,
  toastMessage: copyToastMessage,
  copy,
  clear,
} = useClipboardCopy('Copied coordinates')

function handleOpenUpdate(open: boolean) {
  if (!open) {
    clear()
    emit('close')
  }
}

function copyCoordinates(incident: SosIncident) {
  if (!incident.coords) return
  void copy(incident.coords)
}

function mapLink(incident: SosIncident): string {
  if (incident.latitude === null || incident.longitude === null) return ''
  return `https://www.google.com/maps/search/?api=1&query=${incident.latitude},${incident.longitude}`
}
</script>

<template>
  <ModalDialog
    :open="Boolean(incident)"
    :title="incident ? `Trip Location · ${incident.id}` : ''"
    :subtitle="incident ? `${incident.tripId} · ${incident.corridor}` : undefined"
    size="lg"
    close-label="Close"
    @update:open="handleOpenUpdate"
  >
    <template v-if="incident" #header-meta>
      <StatusBadge
        :label="incident.status"
        :tone="incident.status === 'Active' ? 'danger' : 'success'"
      />
    </template>

    <div v-if="incident" class="space-y-4 text-xs">
      <div
        class="border border-neutral-200 bg-neutral-50 flex flex-col items-center justify-center gap-2 text-center p-6 rounded-lg"
        data-test="sos-map"
      >
        <div class="text-sm font-semibold text-neutral-900">Trip Pickup</div>
        <div class="font-mono text-xs text-neutral-600">
          {{ incident.coords || 'No pin saved' }}
        </div>
        <div class="text-[11px] text-neutral-500">{{ incident.corridor }}</div>
        <a
          v-if="mapLink(incident)"
          :href="mapLink(incident)"
          target="_blank"
          rel="noopener noreferrer"
          class="mt-1 px-3 py-1.5 bg-neutral-900 text-white font-semibold hover:bg-neutral-800 rounded-lg"
        >
          Open in Maps
        </a>
        <p class="text-[11px] text-neutral-500">
          The stop happened during the trip, so the person may be past this point.
        </p>
      </div>

      <div
        class="grid grid-cols-1 sm:grid-cols-2 gap-3 p-3 border border-neutral-200 bg-white rounded-lg"
      >
        <div>
          <div class="text-neutral-500">Triggered By</div>
          <div class="font-semibold text-neutral-900 mt-0.5">{{ incident.triggeredBy }}</div>
          <div class="text-neutral-500 mt-0.5">
            {{ incident.driverName
            }}<template v-if="incident.driverPlate"> · {{ incident.driverPlate }}</template>
          </div>
        </div>
        <div v-if="incident.coords">
          <div class="text-neutral-500">Pickup Coordinates</div>
          <div class="font-mono font-semibold text-neutral-900 mt-0.5">{{ incident.coords }}</div>
          <button
            type="button"
            class="mt-1 inline-flex min-h-6 items-center gap-1 text-neutral-700 hover:text-neutral-900 font-semibold cursor-pointer"
            @click="copyCoordinates(incident)"
          >
            <Icon
              :icon="copied ? 'lucide:check' : 'lucide:copy'"
              class="h-3.5 w-3.5"
              aria-hidden="true"
            />
            <span>Copy Coordinates</span>
          </button>
        </div>
      </div>
    </div>

    <template #footer>
      <button
        type="button"
        class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
        @click="handleOpenUpdate(false)"
      >
        Close
      </button>
    </template>
  </ModalDialog>

  <FloatingToast :message="copyToastMessage" />
</template>
