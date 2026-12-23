<script setup lang="ts">
import { computed, onScopeDispose, ref, watch } from 'vue'
import {
  ConfirmDialog,
  LoadErrorBanner,
  PageHeader,
  ToastBanner,
  formatTimestamp,
  useToast,
} from '@/shared'
import { MAX_QR_CODE_BYTES, usePaymentDetails } from '@/features/credits'

const {
  details,
  loading,
  loaded,
  missing,
  error,
  qrCodeUrl,
  qrCodeLoading,
  qrCodeError,
  retryQrCode,
  refresh,
  save,
} = usePaymentDetails()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const bankName = ref('')
const accountName = ref('')
const accountNumber = ref('')
const qrFile = ref<File | null>(null)
const qrPreview = ref<string | null>(null)
const fileError = ref('')
const previewBroken = ref(false)
const saving = ref(false)
const confirmOverwrite = ref(false)
const fileInput = ref<HTMLInputElement | null>(null)

watch(
  details,
  (current) => {
    bankName.value = current?.bankName ?? ''
    accountName.value = current?.accountName ?? ''
    accountNumber.value = current?.accountNumber ?? ''
  },
  { immediate: true },
)

function setPreview(file: File | null) {
  if (qrPreview.value) URL.revokeObjectURL(qrPreview.value)
  qrPreview.value = file ? URL.createObjectURL(file) : null
}

onScopeDispose(() => setPreview(null))

function clearSelectedFile() {
  qrFile.value = null
  setPreview(null)
  fileError.value = ''
  if (fileInput.value) fileInput.value.value = ''
}

function chooseFile(event: Event) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0] ?? null
  fileError.value = ''
  if (!file) return
  if (file.type !== 'image/png' && file.type !== 'image/jpeg') {
    qrFile.value = null
    setPreview(null)
    fileError.value = 'Choose a PNG or JPEG image.'
    input.value = ''
    return
  }
  if (file.size === 0) {
    qrFile.value = null
    setPreview(null)
    fileError.value = 'The selected file is empty. Choose a PNG or JPEG image.'
    input.value = ''
    return
  }
  if (file.size > MAX_QR_CODE_BYTES) {
    qrFile.value = null
    setPreview(null)
    fileError.value = 'The image must be 5 MB or smaller.'
    input.value = ''
    return
  }
  qrFile.value = file
  setPreview(file)
}

const trimmed = computed(() => ({
  bankName: bankName.value.trim(),
  accountName: accountName.value.trim(),
  accountNumber: accountNumber.value.trim(),
}))
const hasChanges = computed(() => {
  const current = details.value
  return (
    qrFile.value !== null ||
    trimmed.value.bankName !== (current?.bankName ?? '') ||
    trimmed.value.accountName !== (current?.accountName ?? '') ||
    trimmed.value.accountNumber !== (current?.accountNumber ?? '')
  )
})
const missingFields = computed(
  () =>
    !trimmed.value.bankName ||
    !trimmed.value.accountName ||
    !trimmed.value.accountNumber ||
    (!details.value && !qrFile.value),
)
const canSave = computed(
  () => loaded.value && hasChanges.value && !missingFields.value && !saving.value,
)
const showForm = computed(() => loaded.value && (Boolean(details.value) || missing.value))
const shownQrCode = computed(() => qrPreview.value ?? qrCodeUrl.value)

watch(shownQrCode, () => {
  previewBroken.value = false
})

function requestSubmit() {
  if (!canSave.value) return
  if (details.value) {
    confirmOverwrite.value = true
    return
  }
  void executeSave()
}

async function executeSave() {
  if (!canSave.value) return
  saving.value = true
  try {
    const result = await save({ ...trimmed.value, qrCode: qrFile.value })
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    confirmOverwrite.value = false
    clearSelectedFile()
    showToast('Payment details saved. Drivers see them on their next top-up.', 'success')
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="space-y-6 max-w-5xl">
    <PageHeader
      title="Top-up Payment"
      description="The bank account and QR code drivers pay to when they buy credits. One credit costs ₱1."
    >
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/top-ups"
            class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
          >
            Credit Top-ups
          </RouterLink>
          <RouterLink
            to="/payments/top-up-history"
            class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
          >
            Top-up history
          </RouterLink>
        </div>
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <p
      v-if="loaded && missing"
      role="status"
      class="p-3 bg-amber-50 border border-amber-200 text-xs text-amber-900 rounded-lg"
    >
      Drivers cannot top up until you add the bank details and QR code.
    </p>

    <div
      v-if="!loaded && loading"
      role="status"
      aria-busy="true"
      class="bg-white border border-neutral-200 rounded-xl shadow-card p-6 text-xs text-neutral-500"
    >
      Loading top-up payment details…
    </div>

    <form
      v-else-if="showForm"
      class="bg-white border border-neutral-200 rounded-xl shadow-card p-5 grid gap-6 md:grid-cols-[1fr_16rem]"
      @submit.prevent="requestSubmit"
    >
      <div class="space-y-4 text-xs">
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Bank name</span>
          <input
            id="top-up-bank-name"
            v-model="bankName"
            required
            :disabled="saving"
            maxlength="80"
            autocomplete="off"
            placeholder="e.g. BDO Unibank"
            class="h-9 px-2.5 border border-neutral-300 rounded-lg bg-white text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:opacity-60 disabled:cursor-not-allowed"
          />
        </label>
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Account name</span>
          <input
            id="top-up-account-name"
            v-model="accountName"
            required
            :disabled="saving"
            maxlength="80"
            autocomplete="off"
            placeholder="e.g. RideCo Operations"
            class="h-9 px-2.5 border border-neutral-300 rounded-lg bg-white text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:opacity-60 disabled:cursor-not-allowed"
          />
        </label>
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Account number</span>
          <input
            id="top-up-account-number"
            v-model="accountNumber"
            required
            :disabled="saving"
            maxlength="40"
            autocomplete="off"
            placeholder="e.g. 0012 3456 7890"
            class="h-9 px-2.5 border border-neutral-300 rounded-lg bg-white font-mono text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:opacity-60 disabled:cursor-not-allowed"
          />
        </label>
        <div class="flex flex-col gap-1.5">
          <label for="top-up-qr-code" class="font-semibold text-neutral-700">
            {{ details ? 'Replace QR code' : 'QR code' }}
          </label>
          <input
            id="top-up-qr-code"
            ref="fileInput"
            type="file"
            accept="image/png,image/jpeg"
            :disabled="saving"
            :aria-invalid="Boolean(fileError) || undefined"
            aria-describedby="top-up-qr-help"
            class="text-neutral-700 disabled:opacity-60"
            @change="chooseFile"
          />
          <div class="flex flex-wrap items-center justify-between gap-2">
            <span
              id="top-up-qr-help"
              :role="fileError ? 'alert' : undefined"
              :class="fileError ? 'text-rose-700' : 'text-[11px] text-neutral-500'"
            >
              {{ fileError || 'PNG or JPEG, up to 5 MB.' }}
            </span>
            <button
              v-if="qrFile"
              type="button"
              :disabled="saving"
              class="text-[11px] font-semibold text-neutral-600 hover:text-neutral-900 underline cursor-pointer disabled:opacity-40"
              @click="clearSelectedFile"
            >
              Remove selected file
            </button>
          </div>
        </div>

        <div class="flex flex-wrap items-center gap-3 pt-2">
          <button
            type="submit"
            :disabled="!canSave"
            class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          >
            {{ saving ? 'Saving…' : 'Save Payment Details' }}
          </button>
          <span v-if="details" class="text-[11px] text-neutral-500">
            Last changed by {{ details.updatedByName || 'an admin' }} ·
            {{ formatTimestamp(details.updatedAt) }}
          </span>
        </div>
      </div>

      <div
        class="flex flex-col items-center justify-center gap-2 bg-neutral-50 border border-neutral-200 rounded-lg p-3 min-h-56"
      >
        <span
          v-if="qrPreview"
          class="px-2 py-0.5 rounded-full bg-amber-100 text-amber-800 text-[10px] font-semibold"
        >
          New QR preview (unsaved)
        </span>
        <div
          v-if="shownQrCode && !previewBroken"
          class="p-2 bg-white border border-neutral-200 rounded-lg flex items-center justify-center"
        >
          <img
            :src="shownQrCode"
            alt="Payment QR code drivers scan"
            class="max-h-52 object-contain"
            @error="previewBroken = true"
          />
        </div>
        <div v-else-if="previewBroken" class="flex flex-col items-center gap-2 text-center">
          <span role="alert" class="text-xs text-rose-700">Could not preview this QR image.</span>
          <button
            v-if="!qrPreview"
            type="button"
            class="px-3 py-1 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-semibold cursor-pointer press"
            @click="retryQrCode()"
          >
            Retry
          </button>
        </div>
        <span v-else-if="qrCodeLoading" role="status" class="text-xs text-neutral-500">
          Loading QR code…
        </span>
        <div v-else-if="qrCodeError" class="flex flex-col items-center gap-2 text-center">
          <span role="alert" class="text-xs text-rose-700">{{ qrCodeError }}</span>
          <button
            type="button"
            class="px-3 py-1 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-semibold cursor-pointer press"
            @click="retryQrCode()"
          >
            Retry
          </button>
        </div>
        <span v-else class="text-xs text-neutral-500">No QR code yet</span>
      </div>
    </form>

    <ConfirmDialog
      :open="confirmOverwrite"
      :submitting="saving"
      :close-on-confirm="false"
      title="Update live top-up payment details?"
      description="Drivers will immediately see the updated bank account and QR code on their next top-up request."
      confirm-label="Save changes"
      submitting-label="Saving…"
      tone="amber"
      @update:open="confirmOverwrite = $event"
      @confirm="executeSave"
      @cancel="confirmOverwrite = false"
    />
  </div>
</template>
