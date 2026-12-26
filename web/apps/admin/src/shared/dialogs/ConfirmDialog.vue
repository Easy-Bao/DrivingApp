<script setup lang="ts">
import { computed, ref, useId, watch } from 'vue'
import ModalDialog from '@/shared/dialogs/ModalDialog.vue'

const props = withDefaults(
  defineProps<{
    open: boolean
    title: string
    description: string
    confirmLabel?: string
    submittingLabel?: string
    cancelLabel?: string
    tone?: 'neutral' | 'emerald' | 'rose' | 'amber'
    requireReason?: boolean
    reasonLabel?: string
    reasonPlaceholder?: string
    reason?: string
    reasonMaxLength?: number
    submitting?: boolean
    closeOnConfirm?: boolean
  }>(),
  {
    confirmLabel: 'Confirm',
    submittingLabel: undefined,
    cancelLabel: 'Cancel',
    tone: 'neutral',
    requireReason: false,
    reasonLabel: 'Reason / Audit Note',
    reasonPlaceholder: 'Enter brief operational reason...',
    reason: '',
    reasonMaxLength: 500,
    submitting: false,
    closeOnConfirm: true,
  },
)

const emit = defineEmits<{
  (e: 'update:open', value: boolean): void
  (e: 'update:reason', value: string): void
  (e: 'confirm'): void
  (e: 'cancel'): void
}>()

const reasonInputId = useId()
const reasonErrorId = useId()
const reasonTouched = ref(false)

watch(
  () => props.open,
  () => {
    reasonTouched.value = false
  },
)

const reasonError = computed(() =>
  props.requireReason && reasonTouched.value && !props.reason.trim()
    ? 'Enter a reason to continue.'
    : '',
)

const canConfirm = computed(() => {
  if (props.submitting) return false
  if (!props.requireReason) return true
  return props.reason.trim().length > 0
})

const confirmClasses = computed(() => {
  switch (props.tone) {
    case 'emerald':
      return 'bg-emerald-600 hover:bg-emerald-700 text-white shadow-sm'
    case 'rose':
      return 'bg-rose-600 hover:bg-rose-700 text-white shadow-sm'
    case 'amber':
      return 'bg-amber-600 hover:bg-amber-700 text-white shadow-sm'
    default:
      return 'bg-neutral-900 hover:bg-neutral-800 text-white shadow-sm'
  }
})

function closeDialog() {
  if (props.submitting) return
  emit('update:open', false)
  emit('cancel')
}

function handleOpenUpdate(nextOpen: boolean) {
  if (!nextOpen) {
    closeDialog()
  } else {
    emit('update:open', true)
  }
}

function handleConfirm() {
  if (!canConfirm.value) return
  emit('confirm')
  if (props.closeOnConfirm) {
    emit('update:open', false)
  }
}
</script>

<template>
  <ModalDialog
    :open="open"
    :title="title"
    size="md"
    :dismissible="!submitting"
    close-label="Close confirmation dialog"
    @update:open="handleOpenUpdate"
  >
    <div class="space-y-4">
      <p class="text-[13px] text-neutral-600 leading-relaxed text-pretty">
        {{ description }}
      </p>

      <div v-if="requireReason" class="space-y-1.5">
        <div class="flex items-center justify-between gap-2">
          <label :for="reasonInputId" class="block text-xs font-semibold text-neutral-700">
            {{ reasonLabel }}
            <span class="font-normal text-neutral-500">(required)</span>
          </label>
          <span class="text-[11px] tabular-nums text-neutral-400">
            {{ reason.length }}/{{ reasonMaxLength }}
          </span>
        </div>
        <textarea
          :id="reasonInputId"
          :value="reason"
          :disabled="submitting"
          :required="requireReason"
          :aria-required="requireReason || undefined"
          :aria-invalid="Boolean(reasonError) || undefined"
          :aria-describedby="reasonError ? reasonErrorId : undefined"
          :maxlength="reasonMaxLength"
          rows="3"
          :placeholder="reasonPlaceholder"
          class="w-full px-3 py-2 text-xs bg-white border rounded-lg placeholder:text-neutral-500 focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed"
          :class="
            reasonError
              ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
              : 'border-neutral-200 focus:border-neutral-900 focus:ring-neutral-900'
          "
          @input="emit('update:reason', ($event.target as HTMLTextAreaElement).value)"
          @blur="reasonTouched = true"
        />
        <p v-if="reasonError" :id="reasonErrorId" role="alert" class="text-[11px] text-rose-700">
          {{ reasonError }}
        </p>
      </div>
    </div>

    <template #footer>
      <button
        type="button"
        :disabled="submitting"
        class="h-9 px-4 rounded-lg text-xs font-semibold text-neutral-700 bg-white border border-neutral-200 hover:bg-neutral-50 press cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
        @click="closeDialog"
      >
        {{ cancelLabel }}
      </button>
      <button
        type="button"
        :disabled="!canConfirm"
        :aria-busy="submitting || undefined"
        class="h-9 px-4 rounded-lg text-xs font-semibold press cursor-pointer disabled:opacity-40 disabled:cursor-not-allowed"
        :class="confirmClasses"
        @click="handleConfirm"
      >
        {{ submitting ? (submittingLabel ?? 'Processing…') : confirmLabel }}
      </button>
    </template>
  </ModalDialog>
</template>
