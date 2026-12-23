<script setup lang="ts">
import { Icon } from '@iconify/vue'
import FloatingToast from '@/shared/feedback/FloatingToast.vue'
import { formatBookingReference } from '@/shared/utils/format'
import { useClipboardCopy } from '@/shared/composables/use-clipboard-copy'

const props = withDefaults(
  defineProps<{
    bookingId: string
    label?: string
  }>(),
  { label: 'Booking ID' },
)

const { copied, toastMessage, copy } = useClipboardCopy(`Copied ${props.label}`)
</script>

<template>
  <div class="inline-flex items-center gap-1.5 font-mono">
    <span class="font-semibold text-neutral-900 tabular-nums whitespace-nowrap" :title="bookingId">
      {{ formatBookingReference(bookingId) }}
    </span>
    <button
      type="button"
      :title="`Copy ${label}: ${bookingId}`"
      :aria-label="`Copy ${label} ${bookingId}`"
      class="inline-flex items-center justify-center size-6 text-neutral-500 hover:text-neutral-900 hover:bg-neutral-100 transition-colors cursor-pointer shrink-0"
      @click="copy(bookingId)"
    >
      <Icon
        :icon="copied ? 'lucide:check' : 'lucide:copy'"
        class="h-3.5 w-3.5"
        :class="copied ? 'text-emerald-600' : ''"
        aria-hidden="true"
      />
    </button>

    <FloatingToast :message="toastMessage" />
  </div>
</template>
