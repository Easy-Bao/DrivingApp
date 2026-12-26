<script setup lang="ts">
import { computed, onScopeDispose, reactive, ref, watch } from 'vue'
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
const touched = reactive({
  bankName: false,
  accountName: false,
  accountNumber: false,
  qrCode: false,
})
const qrFile = ref<File | null>(null)
const qrPreview = ref<string | null>(null)
const fileError = ref('')
const previewBroken = ref(false)
const saving = ref(false)
const confirmOverwrite = ref(false)
const bankNameInput = ref<HTMLInputElement | null>(null)
const accountNameInput = ref<HTMLInputElement | null>(null)
const accountNumberInput = ref<HTMLInputElement | null>(null)
const fileInput = ref<HTMLInputElement | null>(null)

watch(
  details,
  (current) => {
    bankName.value = current?.bankName ?? ''
    accountName.value = current?.accountName ?? ''
    accountNumber.value = current?.accountNumber ?? ''
    touched.bankName = false
    touched.accountName = false
    touched.accountNumber = false
    touched.qrCode = false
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
  touched.qrCode = true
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

const bankNameError = computed(() =>
  touched.bankName && !trimmed.value.bankName ? 'Enter the bank name.' : '',
)
const accountNameError = computed(() =>
  touched.accountName && !trimmed.value.accountName ? 'Enter the account name.' : '',
)
const accountNumberError = computed(() =>
  touched.accountNumber && !trimmed.value.accountNumber ? 'Enter the account number.' : '',
)
const qrError = computed(() => {
  if (fileError.value) return fileError.value
  if (touched.qrCode && !details.value && !qrFile.value) return 'Upload a QR code image.'
  return ''
})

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
  touched.bankName = true
  touched.accountName = true
  touched.accountNumber = true
  touched.qrCode = true
  if (bankNameError.value) {
    bankNameInput.value?.focus()
    return
  }
  if (accountNameError.value) {
    accountNameInput.value?.focus()
    return
  }
  if (accountNumberError.value) {
    accountNumberInput.value?.focus()
    return
  }
  if (!details.value && qrError.value) {
    fileInput.value?.focus()
    return
  }
  if (!canSave.value) return
  if (details.value && !qrFile.value) {
    fileError.value = ''
  }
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
  <div class="space-y-5">
    <PageHeader title="Top-up Payment">
      <template #actions>
        <div class="flex flex-wrap items-center gap-2">
          <RouterLink
            to="/payments/top-ups"
            class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
          >
            Credit Top-ups
          </RouterLink>
          <RouterLink
            to="/payments/top-up-history"
            class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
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
      class="px-3.5 py-2.5 bg-amber-50 border border-amber-200 text-xs text-amber-900 rounded-lg"
    >
      Drivers cannot top up until you add the bank details and QR code.
    </p>

    <div
      v-if="!loaded && loading"
      role="status"
      aria-busy="true"
      class="surface-card p-5 grid gap-6 md:grid-cols-[minmax(0,1fr)_18rem] lg:grid-cols-[minmax(0,1fr)_22rem]"
    >
      <span class="sr-only">Loading top-up payment details…</span>
      <div class="space-y-4" aria-hidden="true">
        <div v-for="item in 4" :key="item" class="space-y-2">
          <div class="h-3 w-24 rounded bg-neutral-100" />
          <div class="h-9 w-full rounded-lg bg-neutral-100" />
        </div>
      </div>
      <div class="rounded-lg bg-neutral-50 min-h-56" aria-hidden="true" />
    </div>

    <form
      v-else-if="showForm"
      novalidate
      class="surface-card p-5 grid gap-6 md:grid-cols-[minmax(0,1fr)_18rem] lg:grid-cols-[minmax(0,1fr)_22rem]"
      @submit.prevent="requestSubmit"
    >
      <div class="space-y-4 text-xs">
        <div class="flex flex-col gap-1.5">
          <label for="top-up-bank-name" class="font-medium text-neutral-700">Bank name</label>
          <input
            id="top-up-bank-name"
            ref="bankNameInput"
            v-model="bankName"
            required
            :disabled="saving"
            maxlength="80"
            autocomplete="off"
            placeholder="BDO Unibank"
            :aria-invalid="Boolean(bankNameError) || undefined"
            :aria-describedby="bankNameError ? 'top-up-bank-name-error' : undefined"
            class="h-9 px-3 border rounded-lg bg-white text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:ring-1 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
            :class="
              bankNameError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="touched.bankName = true"
          />
          <p
            v-if="bankNameError"
            id="top-up-bank-name-error"
            role="alert"
            class="text-[11px] font-medium text-rose-700"
          >
            {{ bankNameError }}
          </p>
        </div>
        <div class="flex flex-col gap-1.5">
          <label for="top-up-account-name" class="font-medium text-neutral-700">Account name</label>
          <input
            id="top-up-account-name"
            ref="accountNameInput"
            v-model="accountName"
            required
            :disabled="saving"
            maxlength="80"
            autocomplete="off"
            placeholder="RideCo Operations"
            :aria-invalid="Boolean(accountNameError) || undefined"
            :aria-describedby="accountNameError ? 'top-up-account-name-error' : undefined"
            class="h-9 px-3 border rounded-lg bg-white text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:ring-1 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
            :class="
              accountNameError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="touched.accountName = true"
          />
          <p
            v-if="accountNameError"
            id="top-up-account-name-error"
            role="alert"
            class="text-[11px] font-medium text-rose-700"
          >
            {{ accountNameError }}
          </p>
        </div>
        <div class="flex flex-col gap-1.5">
          <label for="top-up-account-number" class="font-medium text-neutral-700">
            Account number
          </label>
          <input
            id="top-up-account-number"
            ref="accountNumberInput"
            v-model="accountNumber"
            required
            :disabled="saving"
            maxlength="40"
            autocomplete="off"
            placeholder="0012 3456 7890"
            :aria-invalid="Boolean(accountNumberError) || undefined"
            :aria-describedby="accountNumberError ? 'top-up-account-number-error' : undefined"
            class="h-9 px-3 border rounded-lg bg-white font-mono text-neutral-900 placeholder:text-neutral-400 focus:outline-none focus:ring-1 disabled:opacity-60 disabled:cursor-not-allowed transition-colors"
            :class="
              accountNumberError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="touched.accountNumber = true"
          />
          <p
            v-if="accountNumberError"
            id="top-up-account-number-error"
            role="alert"
            class="text-[11px] font-medium text-rose-700"
          >
            {{ accountNumberError }}
          </p>
        </div>
        <div class="flex flex-col gap-1.5">
          <label
            for="top-up-qr-code"
            title="PNG or JPEG, up to 5 MB."
            class="font-medium text-neutral-700"
          >
            {{ details ? 'Replace QR code' : 'QR code' }}
          </label>
          <input
            id="top-up-qr-code"
            ref="fileInput"
            type="file"
            accept="image/png,image/jpeg"
            :disabled="saving"
            :aria-invalid="Boolean(qrError) || undefined"
            :aria-describedby="qrError ? 'top-up-qr-help' : undefined"
            class="text-neutral-700 disabled:opacity-60"
            @change="chooseFile"
            @blur="touched.qrCode = true"
          />
          <div v-if="qrError || qrFile" class="flex flex-wrap items-center justify-between gap-2">
            <span
              v-if="qrError"
              id="top-up-qr-help"
              role="alert"
              class="text-[11px] font-medium text-rose-700"
            >
              {{ qrError }}
            </span>
            <button
              v-if="qrFile"
              type="button"
              :disabled="saving"
              class="text-[11px] font-medium text-neutral-600 hover:text-neutral-900 underline cursor-pointer disabled:opacity-40"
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
            class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          >
            {{ saving ? 'Saving…' : 'Save Payment Details' }}
          </button>
          <span v-if="details" class="text-[11px] text-neutral-500">
            Last changed by {{ details.updatedByName || 'an admin' }} on
            {{ formatTimestamp(details.updatedAt) }}
          </span>
        </div>
      </div>

      <div
        class="flex flex-col items-center justify-center gap-2 bg-neutral-50 rounded-lg p-3 min-h-56"
      >
        <span
          v-if="qrPreview"
          class="px-2 py-0.5 rounded-full bg-amber-100 text-amber-800 text-[10px] font-semibold"
        >
          Unsaved preview
        </span>
        <div
          v-if="shownQrCode && !previewBroken"
          class="p-2 bg-white rounded-lg flex items-center justify-center"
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
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-medium cursor-pointer press"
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
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-medium cursor-pointer press"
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
