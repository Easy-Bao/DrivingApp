<script setup lang="ts">
import { computed, onScopeDispose, ref, watch } from 'vue'
import { LoadErrorBanner, PageHeader, ToastBanner, formatTimestamp, useToast } from '@/shared'
import { MAX_QR_CODE_BYTES, usePaymentDetails } from '@/features/credits'

const { details, loading, loaded, missing, error, qrCodeUrl, qrCodeError, refresh, save } =
  usePaymentDetails()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const bankName = ref('')
const accountName = ref('')
const accountNumber = ref('')
const qrFile = ref<File | null>(null)
const qrPreview = ref<string | null>(null)
const fileError = ref('')
const saving = ref(false)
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

function chooseFile(event: Event) {
  const input = event.target as HTMLInputElement
  const file = input.files?.[0] ?? null
  fileError.value = ''
  if (!file) return
  if (file.type !== 'image/png' && file.type !== 'image/jpeg') {
    fileError.value = 'Choose a PNG or JPEG image.'
    input.value = ''
    return
  }
  if (file.size > MAX_QR_CODE_BYTES) {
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
const canSave = computed(() => hasChanges.value && !missingFields.value && !saving.value)
const shownQrCode = computed(() => qrPreview.value ?? qrCodeUrl.value)

async function submit() {
  if (!canSave.value) return
  saving.value = true
  try {
    const result = await save({ ...trimmed.value, qrCode: qrFile.value })
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    qrFile.value = null
    setPreview(null)
    if (fileInput.value) fileInput.value.value = ''
    showToast('Payment details saved. Drivers see them on their next top-up.', 'success')
  } finally {
    saving.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Top-up Payment"
      description="The bank account and QR code drivers pay to when they buy credits. One credit costs ₱1."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <p
      v-if="loaded && missing"
      class="p-3 bg-amber-50 border border-amber-200 text-xs text-amber-900 rounded-lg"
    >
      Drivers cannot top up until you add the bank details and QR code.
    </p>

    <form
      class="bg-white border border-neutral-200 rounded-xl shadow-card p-5 grid gap-6 md:grid-cols-[1fr_16rem]"
      @submit.prevent="submit"
    >
      <div class="space-y-4 text-xs">
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Bank name</span>
          <input
            id="top-up-bank-name"
            v-model="bankName"
            maxlength="80"
            autocomplete="off"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900"
          />
        </label>
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Account name</span>
          <input
            id="top-up-account-name"
            v-model="accountName"
            maxlength="80"
            autocomplete="off"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900"
          />
        </label>
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">Account number</span>
          <input
            id="top-up-account-number"
            v-model="accountNumber"
            maxlength="40"
            autocomplete="off"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white font-mono text-neutral-900"
          />
        </label>
        <label class="flex flex-col gap-1.5">
          <span class="font-semibold text-neutral-700">
            {{ details ? 'Replace QR code' : 'QR code' }}
          </span>
          <input
            id="top-up-qr-code"
            ref="fileInput"
            type="file"
            accept="image/png,image/jpeg"
            class="text-neutral-700"
            @change="chooseFile"
          />
          <span v-if="fileError" class="text-rose-700">{{ fileError }}</span>
          <span v-else class="text-[11px] text-neutral-500">PNG or JPEG, up to 5 MB.</span>
        </label>

        <div class="flex flex-wrap items-center gap-3 pt-2">
          <button
            type="submit"
            :disabled="!canSave"
            class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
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
        <img
          v-if="shownQrCode"
          :src="shownQrCode"
          alt="Payment QR code drivers scan"
          class="max-h-56 object-contain bg-white rounded-lg"
        />
        <span v-else-if="qrCodeError" class="text-xs text-rose-700">{{ qrCodeError }}</span>
        <span v-else class="text-xs text-neutral-500">No QR code yet</span>
      </div>
    </form>
  </div>
</template>
