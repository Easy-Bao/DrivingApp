<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  LoadErrorBanner,
  ModalDialog,
  StatusBadge,
  ToastBanner,
  formatTimestamp,
  isIsoDateExpired,
  parseIsoDateParts,
  todayIsoDate,
  useSafeBack,
  useSafeRouteParam,
  useToast,
  type BadgeTone,
} from '@/shared'
import { DocumentPreviewPane, rejectionGroundsFor, useDocumentContent } from '@/features/documents'
import {
  pendingDocuments,
  useDriverApplication,
  type ApplicationDocument,
  type DriverApplication,
} from '@/features/users'

const applicationId = useSafeRouteParam('id')
const goBack = useSafeBack('/users/driver-applications')
const {
  application,
  notFound,
  loaded,
  loading,
  error,
  refresh,
  approveDocument,
  approveApplication,
  rejectDocument,
} = useDriverApplication(applicationId)
const preview = useDocumentContent()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const viewingDoc = ref<ApplicationDocument | null>(null)
const viewingExpiry = ref('')
const viewingExpiryTouched = ref(false)
const rejectingDoc = ref<ApplicationDocument | null>(null)
const rejectionGround = ref('')
const rejectionNote = ref('')
const rejectionTouched = ref(false)
const showApproveDialog = ref(false)
const expiryDates = reactive<Record<number, string>>({})
const expiryTouched = reactive<Record<number, boolean>>({})
const submitting = ref(false)
const minExpiryDate = ref(todayIsoDate())

const isActiveAccount = computed(() => application.value?.accountStatus === 'active')
const pending = computed(() => (application.value ? pendingDocuments(application.value) : []))
const pendingWithExpiry = computed(() => pending.value.filter((item) => item.needsExpiry))
const canApprove = computed(
  () =>
    isActiveAccount.value &&
    application.value?.status === 'Pending Review' &&
    pending.value.length > 0 &&
    !submitting.value,
)

function expiryValidationMessage(value: string, touched = false): string | null {
  const trimmed = value.trim()
  if (!trimmed) return touched ? 'Enter the expiry date.' : null
  if (!parseIsoDateParts(trimmed)) return 'Enter a valid date.'
  if (isIsoDateExpired(trimmed)) return 'Expiry date cannot be in the past.'
  return null
}

const approvalReady = computed(() =>
  pending.value.every((document) => {
    if (!document.needsExpiry) return true
    const value = (expiryDates[document.id] ?? '').trim()
    return Boolean(value) && expiryValidationMessage(value) === null
  }),
)

const viewingExpiryError = computed(() =>
  viewingDoc.value?.needsExpiry
    ? expiryValidationMessage(viewingExpiry.value, viewingExpiryTouched.value)
    : null,
)
const canApproveViewingDoc = computed(() => {
  const doc = viewingDoc.value
  if (!doc || doc.status !== 'pending' || !isActiveAccount.value || submitting.value) return false
  if (!doc.needsExpiry) return true
  return Boolean(viewingExpiry.value.trim()) && viewingExpiryError.value === null
})

const rejectionReason = computed(() =>
  [rejectionGround.value.trim(), rejectionNote.value.trim()].filter(Boolean).join('. '),
)

const rejectionError = computed(() =>
  rejectionTouched.value && !rejectionReason.value ? 'Choose a reason or add details.' : '',
)

function getStatusTone(status: DriverApplication['status']): BadgeTone {
  if (status === 'Approved') return 'success'
  if (status === 'Needs Re-upload') return 'danger'
  if (status === 'Incomplete') return 'neutral'
  return 'warning'
}

function documentTone(document: ApplicationDocument | null): BadgeTone {
  if (!document) return 'neutral'
  if (document.status === 'approved') return 'success'
  if (document.status === 'rejected') return 'danger'
  return 'warning'
}

function documentStatusLabel(document: ApplicationDocument | null): string {
  if (!document) return 'Not uploaded'
  if (document.status === 'approved') return 'Approved'
  if (document.status === 'rejected') return 'Rejected'
  return 'Pending Review'
}

function openDocument(document: ApplicationDocument) {
  minExpiryDate.value = todayIsoDate()
  viewingDoc.value = document
  viewingExpiry.value = expiryDates[document.id] ?? ''
  viewingExpiryTouched.value = false
  void preview.open(document.id)
}

function closeDocument() {
  if (submitting.value) return
  viewingDoc.value = null
  viewingExpiry.value = ''
  viewingExpiryTouched.value = false
  preview.release()
}

function openReject(document: ApplicationDocument) {
  if (submitting.value) return
  viewingDoc.value = null
  viewingExpiry.value = ''
  viewingExpiryTouched.value = false
  preview.release()
  rejectingDoc.value = document
  rejectionGround.value = ''
  rejectionNote.value = ''
  rejectionTouched.value = false
}

function closeReject() {
  if (submitting.value) return
  rejectingDoc.value = null
  rejectionTouched.value = false
}

function openApprove() {
  minExpiryDate.value = todayIsoDate()
  for (const key of Object.keys(expiryDates)) delete expiryDates[Number(key)]
  for (const key of Object.keys(expiryTouched)) delete expiryTouched[Number(key)]
  showApproveDialog.value = true
}

function closeApprove() {
  if (submitting.value) return
  showApproveDialog.value = false
}

async function handleApproveViewingDoc() {
  if (!viewingDoc.value || !canApproveViewingDoc.value) return
  submitting.value = true
  try {
    const result = await approveDocument(viewingDoc.value, viewingExpiry.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
    viewingDoc.value = null
    viewingExpiry.value = ''
    preview.release()
  } finally {
    submitting.value = false
  }
}

async function handleApprove() {
  if (!approvalReady.value || submitting.value) return
  submitting.value = true
  try {
    const result = await approveApplication({ ...expiryDates })
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showApproveDialog.value = false
    showToast(result.message, 'success')
  } finally {
    submitting.value = false
  }
}

async function handleReject() {
  if (!rejectingDoc.value || !rejectionReason.value || submitting.value) return
  submitting.value = true
  try {
    const result = await rejectDocument(rejectingDoc.value, rejectionReason.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    rejectingDoc.value = null
    showToast(result.message, 'warning')
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-5 max-w-5xl">
    <button
      type="button"
      class="inline-flex h-8 items-center gap-1.5 text-xs font-medium text-neutral-600 hover:text-neutral-900 cursor-pointer"
      @click="goBack"
    >
      <Icon icon="lucide:arrow-left" class="text-sm" aria-hidden="true" />
      <span>Back</span>
    </button>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner v-if="!notFound" :message="error" :retrying="loading" @retry="refresh()" />

    <div v-if="application" class="space-y-5">
      <section class="surface-card p-5 space-y-4">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div>
            <h1 class="text-xl font-semibold text-neutral-950">{{ application.applicant }}</h1>
            <div class="text-xs font-mono text-neutral-500 mt-0.5">{{ application.ref }}</div>
          </div>
          <StatusBadge
            v-if="application.status !== 'Approved'"
            :label="application.status"
            :tone="getStatusTone(application.status)"
          />
          <span v-else class="text-xs font-medium text-emerald-700">Approved</span>
        </div>
        <dl class="detail-grid text-xs">
          <div>
            <dt class="text-neutral-500">Email</dt>
            <dd class="font-medium text-neutral-900 wrap-anywhere">{{ application.email }}</dd>
          </div>
          <div>
            <dt class="text-neutral-500">Phone</dt>
            <dd class="font-medium text-neutral-900 tabular-nums">{{ application.phone }}</dd>
          </div>
          <div>
            <dt class="text-neutral-500">Vehicle</dt>
            <dd class="flex flex-wrap items-center gap-x-2 font-medium text-neutral-900">
              <span>{{ application.vehicleType || '—' }}</span>
              <span v-if="application.plate" class="font-mono text-neutral-500">
                {{ application.plate }}
              </span>
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Signed up</dt>
            <dd class="font-medium text-neutral-900">
              {{ formatTimestamp(application.appliedAt) }}
            </dd>
          </div>
        </dl>
        <div
          v-if="!isActiveAccount"
          role="alert"
          class="p-3 rounded-lg bg-rose-50 text-xs text-rose-800 flex flex-wrap items-center justify-between gap-2"
        >
          <span class="font-medium">
            This account is {{ application.accountStatus }}. Reactivate the driver account before
            approving documents.
          </span>
          <RouterLink
            to="/users/drivers"
            class="font-semibold underline text-rose-900 hover:text-rose-700"
          >
            Manage drivers
          </RouterLink>
        </div>
      </section>

      <section class="surface-card overflow-hidden">
        <h2 class="px-5 py-3 border-b border-neutral-100 text-sm font-semibold text-neutral-900">
          Documents
        </h2>
        <ul class="divide-y divide-neutral-100">
          <li
            v-for="slot in application.slots"
            :key="slot.type"
            class="px-5 py-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 text-xs"
          >
            <div class="space-y-1">
              <div class="flex flex-wrap items-center gap-2">
                <span class="font-semibold text-neutral-900">{{ slot.docType }}</span>
                <StatusBadge
                  v-if="slot.document?.status !== 'approved'"
                  :label="documentStatusLabel(slot.document)"
                  :tone="documentTone(slot.document)"
                />
                <span v-else class="text-emerald-700 font-medium">Approved</span>
              </div>
              <div
                v-if="slot.document"
                class="flex flex-wrap items-center gap-x-3 text-neutral-500"
              >
                <span>Uploaded {{ formatTimestamp(slot.document.submittedAt) }}</span>
                <span v-if="slot.document.expiresOn" class="tabular-nums">
                  Expires {{ slot.document.expiresOn }}
                </span>
              </div>
              <p v-else class="text-neutral-500">Not uploaded yet.</p>
              <p v-if="slot.document?.status === 'rejected'" class="text-rose-700">
                {{ slot.document.rejectionReason || 'Rejected' }}
              </p>
            </div>
            <div v-if="slot.document" class="flex items-center gap-2 shrink-0">
              <button type="button" class="row-action press" @click="openDocument(slot.document)">
                View
              </button>
              <button
                v-if="slot.document.status === 'pending'"
                type="button"
                class="h-8 px-3 rounded-lg border border-rose-300 text-rose-700 hover:bg-rose-50 font-medium cursor-pointer press"
                @click="openReject(slot.document)"
              >
                Reject
              </button>
            </div>
          </li>
        </ul>
      </section>

      <div
        class="surface-card p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
        :class="canApprove ? 'sticky bottom-0 z-10 shadow-raised' : ''"
      >
        <div class="text-xs text-neutral-600">
          <span v-if="!isActiveAccount" class="text-rose-700 font-medium">
            Approval is paused while this account is {{ application.accountStatus }}.
          </span>
          <span v-else-if="application.status === 'Pending Review'">
            Check each document, then approve to let this driver go online.
          </span>
          <span v-else-if="application.status === 'Approved'" class="text-emerald-700 font-medium">
            Verified. This driver can go online.
          </span>
          <span
            v-else-if="application.status === 'Needs Re-upload'"
            class="text-rose-700 font-medium"
          >
            Waiting for the driver to upload a new copy.
          </span>
          <span v-else>Waiting for the driver to upload every document.</span>
        </div>
        <button
          v-if="canApprove"
          type="button"
          class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press shrink-0"
          @click="openApprove"
        >
          Approve Application
        </button>
      </div>
    </div>

    <div v-else-if="notFound" class="surface-card p-8 text-center text-xs text-neutral-500">
      <p class="font-semibold text-neutral-900">Application Not Found</p>
      <p class="mt-1">No driver matches ID {{ applicationId }}.</p>
      <button
        type="button"
        class="mt-4 h-8 px-4 rounded-lg bg-neutral-900 text-white text-xs font-semibold cursor-pointer press"
        @click="goBack"
      >
        Back
      </button>
    </div>

    <div
      v-else-if="!loaded && !error"
      role="status"
      aria-busy="true"
      class="surface-card p-5 space-y-4"
    >
      <span class="sr-only">Loading application…</span>
      <div class="h-5 w-44 rounded bg-neutral-100" aria-hidden="true" />
      <div class="grid grid-cols-2 sm:grid-cols-4 gap-4" aria-hidden="true">
        <div v-for="item in 4" :key="item" class="h-10 rounded bg-neutral-50" />
      </div>
    </div>

    <ModalDialog
      :open="Boolean(viewingDoc)"
      :title="viewingDoc?.docType ?? ''"
      :subtitle="application?.applicant"
      size="md"
      :dismissible="!submitting"
      close-label="Close"
      @update:open="!$event && closeDocument()"
    >
      <div v-if="viewingDoc" class="space-y-3 text-xs">
        <DocumentPreviewPane
          :url="preview.url.value"
          :loading="preview.loading.value"
          :error="preview.error.value"
          :content-type="viewingDoc.contentType"
          :title="viewingDoc.docType"
          :alt="`${viewingDoc.docType} from ${application?.applicant ?? 'the driver'}`"
          @retry="preview.open(viewingDoc.id)"
        />

        <label
          v-if="viewingDoc.status === 'pending' && viewingDoc.needsExpiry && isActiveAccount"
          title="Enter the expiry date printed on this document to approve it directly."
          class="flex flex-col gap-1.5 bg-neutral-50 p-3 rounded-lg"
        >
          <span class="text-xs font-medium text-neutral-700">Expiry date</span>
          <input
            v-model="viewingExpiry"
            data-test="viewing-expiry"
            type="date"
            required
            :min="minExpiryDate"
            :disabled="submitting"
            :aria-invalid="Boolean(viewingExpiryError) || undefined"
            :aria-describedby="viewingExpiryError ? 'viewing-expiry-error' : undefined"
            class="h-9 px-2.5 border rounded-lg bg-white text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-100"
            :class="
              viewingExpiryError
                ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="viewingExpiryTouched = true"
          />
          <span
            v-if="viewingExpiryError"
            id="viewing-expiry-error"
            role="alert"
            class="text-[11px] text-rose-700"
          >
            {{ viewingExpiryError }}
          </span>
        </label>
      </div>
      <template v-if="viewingDoc?.status === 'pending'" #footer>
        <div class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            type="button"
            :disabled="submitting"
            class="h-8 px-3 rounded-lg border border-rose-300 bg-white text-rose-700 hover:bg-rose-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
            @click="viewingDoc && openReject(viewingDoc)"
          >
            Reject
          </button>
          <div class="flex items-center gap-2">
            <button
              type="button"
              :disabled="submitting"
              class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
              @click="closeDocument"
            >
              Close
            </button>
            <button
              v-if="isActiveAccount"
              type="button"
              :disabled="!canApproveViewingDoc"
              class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
              @click="handleApproveViewingDoc"
            >
              {{ submitting ? 'Approving…' : 'Approve Document' }}
            </button>
          </div>
        </div>
      </template>
    </ModalDialog>

    <ModalDialog
      :open="showApproveDialog"
      title="Approve application"
      :subtitle="application?.applicant"
      size="md"
      :dismissible="!submitting"
      close-label="Cancel"
      @update:open="!$event && closeApprove()"
    >
      <div class="space-y-3 text-xs">
        <p class="text-neutral-700">
          {{
            pendingWithExpiry.length > 0
              ? 'Enter the expiry date printed on each dated document to verify this driver.'
              : 'Approves the remaining pending documents and verifies this driver.'
          }}
        </p>
        <label v-for="document in pendingWithExpiry" :key="document.id" class="flex flex-col gap-1">
          <span class="font-medium text-neutral-800">{{ document.docType }} expiry date</span>
          <input
            v-model="expiryDates[document.id]"
            :data-test="`expiry-${document.type}`"
            type="date"
            required
            :min="minExpiryDate"
            :disabled="submitting"
            :aria-invalid="
              Boolean(
                expiryValidationMessage(
                  expiryDates[document.id] ?? '',
                  Boolean(expiryTouched[document.id]),
                ),
              ) || undefined
            "
            :aria-describedby="
              expiryValidationMessage(
                expiryDates[document.id] ?? '',
                Boolean(expiryTouched[document.id]),
              )
                ? `expiry-${document.id}-error`
                : undefined
            "
            class="h-9 px-2.5 border rounded-lg bg-white text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-100"
            :class="
              expiryValidationMessage(
                expiryDates[document.id] ?? '',
                Boolean(expiryTouched[document.id]),
              )
                ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="expiryTouched[document.id] = true"
          />
          <span
            v-if="
              expiryValidationMessage(
                expiryDates[document.id] ?? '',
                Boolean(expiryTouched[document.id]),
              )
            "
            :id="`expiry-${document.id}-error`"
            role="alert"
            class="text-[11px] text-rose-700"
          >
            {{
              expiryValidationMessage(
                expiryDates[document.id] ?? '',
                Boolean(expiryTouched[document.id]),
              )
            }}
          </span>
        </label>
      </div>
      <template #footer>
        <button
          type="button"
          :disabled="submitting"
          class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
          @click="closeApprove"
        >
          Cancel
        </button>
        <button
          type="button"
          :disabled="!approvalReady || submitting"
          class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="handleApprove"
        >
          {{ submitting ? 'Approving…' : 'Approve and Verify' }}
        </button>
      </template>
    </ModalDialog>

    <ModalDialog
      :open="Boolean(rejectingDoc)"
      :title="rejectingDoc ? `Reject ${rejectingDoc.docType}` : ''"
      :subtitle="application?.applicant"
      size="md"
      :dismissible="!submitting"
      close-label="Cancel"
      @update:open="!$event && closeReject()"
    >
      <div class="space-y-2.5 text-xs">
        <div class="space-y-1">
          <span
            id="application-rejection-ground-label"
            class="block text-xs font-medium text-neutral-700"
          >
            Reason for rejection
          </span>
          <BaseSelect
            v-model="rejectionGround"
            aria-labelledby="application-rejection-ground-label"
            placeholder="Choose a reason..."
            full-width
            :disabled="submitting"
            :options="rejectingDoc ? rejectionGroundsFor(rejectingDoc.type) : []"
          />
        </div>
        <div class="flex items-center justify-between gap-2">
          <label
            for="application-rejection-note"
            class="block text-xs font-medium text-neutral-700"
          >
            Additional details (optional)
          </label>
          <span class="text-[11px] tabular-nums text-neutral-500">
            {{ rejectionNote.length }}/300
          </span>
        </div>
        <textarea
          id="application-rejection-note"
          v-model="rejectionNote"
          rows="2"
          maxlength="300"
          :disabled="submitting"
          :aria-invalid="Boolean(rejectionError) || undefined"
          :aria-describedby="rejectionError ? 'application-rejection-error' : undefined"
          placeholder="Add details for the driver (optional)"
          class="w-full px-2.5 py-2 border rounded-lg bg-white text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-100 disabled:cursor-not-allowed"
          :class="
            rejectionError
              ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
              : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
          "
          @blur="rejectionTouched = true"
        />
        <p
          v-if="rejectionError"
          id="application-rejection-error"
          role="alert"
          class="text-[11px] text-rose-700"
        >
          {{ rejectionError }}
        </p>
      </div>
      <template #footer>
        <button
          type="button"
          :disabled="submitting"
          class="h-8 px-3 rounded-lg border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
          @click="closeReject"
        >
          Cancel
        </button>
        <button
          type="button"
          :disabled="!rejectionReason || submitting"
          class="h-8 px-4 rounded-lg bg-rose-600 hover:bg-rose-700 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="handleReject"
        >
          {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
