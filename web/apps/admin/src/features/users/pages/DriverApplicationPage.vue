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
import { REJECTION_GROUNDS, useDocumentContent } from '@/features/documents'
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
const rejectingDoc = ref<ApplicationDocument | null>(null)
const rejectionGround = ref('')
const rejectionNote = ref('')
const showApproveDialog = ref(false)
const expiryDates = reactive<Record<number, string>>({})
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

function expiryValidationMessage(value: string): string | null {
  const trimmed = value.trim()
  if (!trimmed) return null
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
  viewingDoc.value?.needsExpiry ? expiryValidationMessage(viewingExpiry.value) : null,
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
  void preview.open(document.id)
}

function closeDocument() {
  if (submitting.value) return
  viewingDoc.value = null
  viewingExpiry.value = ''
  preview.release()
}

function openReject(document: ApplicationDocument) {
  if (submitting.value) return
  viewingDoc.value = null
  viewingExpiry.value = ''
  preview.release()
  rejectingDoc.value = document
  rejectionGround.value = ''
  rejectionNote.value = ''
}

function closeReject() {
  if (submitting.value) return
  rejectingDoc.value = null
}

function openApprove() {
  minExpiryDate.value = todayIsoDate()
  for (const key of Object.keys(expiryDates)) delete expiryDates[Number(key)]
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
  <div class="space-y-6">
    <button
      type="button"
      class="inline-flex items-center space-x-1.5 text-xs font-semibold text-neutral-700 hover:text-neutral-900 cursor-pointer"
      @click="goBack"
    >
      <Icon icon="lucide:arrow-left" class="text-sm" aria-hidden="true" />
      <span>Back</span>
    </button>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner v-if="!notFound" :message="error" :retrying="loading" @retry="refresh()" />

    <div v-if="application" class="space-y-6">
      <section class="bg-white border border-neutral-200 p-5 rounded-xl shadow-card space-y-4">
        <div class="flex flex-wrap items-start justify-between gap-3">
          <div>
            <div class="text-[11px] font-mono text-neutral-500">{{ application.ref }}</div>
            <h1 class="text-lg font-semibold text-neutral-950">{{ application.applicant }}</h1>
          </div>
          <StatusBadge :label="application.status" :tone="getStatusTone(application.status)" />
        </div>
        <dl class="grid grid-cols-2 lg:grid-cols-4 gap-3 text-xs">
          <div>
            <dt class="text-neutral-500">Email</dt>
            <dd class="font-medium text-neutral-900 break-all">{{ application.email }}</dd>
          </div>
          <div>
            <dt class="text-neutral-500">Phone</dt>
            <dd class="font-medium text-neutral-900 font-mono">{{ application.phone }}</dd>
          </div>
          <div>
            <dt class="text-neutral-500">Vehicle</dt>
            <dd class="font-medium text-neutral-900">
              {{ application.vehicleType || '—' }}
              <span v-if="application.plate" class="font-mono">· {{ application.plate }}</span>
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
          class="p-3 rounded-lg border border-rose-200 bg-rose-50 text-xs text-rose-800 flex flex-wrap items-center justify-between gap-2"
        >
          <span class="font-semibold">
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

      <section class="bg-white border border-neutral-200 rounded-xl shadow-card overflow-hidden">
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
              <div class="flex items-center gap-2">
                <span class="font-semibold text-neutral-900">{{ slot.docType }}</span>
                <StatusBadge
                  :label="documentStatusLabel(slot.document)"
                  :tone="documentTone(slot.document)"
                />
              </div>
              <p v-if="slot.document" class="text-neutral-500">
                Uploaded {{ formatTimestamp(slot.document.submittedAt) }}
                <template v-if="slot.document.expiresOn">
                  · Expires {{ slot.document.expiresOn }}
                </template>
              </p>
              <p v-else class="text-neutral-500">The driver has not uploaded this yet.</p>
              <p v-if="slot.document?.status === 'rejected'" class="text-rose-700">
                {{ slot.document.rejectionReason || 'Rejected' }}
              </p>
            </div>
            <div v-if="slot.document" class="flex items-center gap-2 shrink-0">
              <button
                type="button"
                class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-900 font-semibold cursor-pointer press"
                @click="openDocument(slot.document)"
              >
                View
              </button>
              <button
                v-if="slot.document.status === 'pending'"
                type="button"
                class="px-3 py-1.5 border border-rose-300 text-rose-700 hover:bg-rose-50 font-semibold cursor-pointer press"
                @click="openReject(slot.document)"
              >
                Reject
              </button>
            </div>
          </li>
        </ul>
      </section>

      <div
        class="bg-white border border-neutral-200 p-4 flex flex-col sm:flex-row sm:items-center justify-between gap-3 rounded-xl shadow-card"
      >
        <div class="text-xs text-neutral-600">
          <span v-if="!isActiveAccount" class="text-rose-700 font-semibold">
            Approval is paused while this account is {{ application.accountStatus }}.
          </span>
          <span v-else-if="application.status === 'Pending Review'">
            Check each document, then approve to let this driver go online.
          </span>
          <span
            v-else-if="application.status === 'Approved'"
            class="text-emerald-700 font-semibold"
          >
            Verified. This driver can go online.
          </span>
          <span
            v-else-if="application.status === 'Needs Re-upload'"
            class="text-rose-700 font-semibold"
          >
            Waiting for the driver to upload a new copy.
          </span>
          <span v-else>Waiting for the driver to upload every document.</span>
        </div>
        <button
          v-if="canApprove"
          type="button"
          class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press shrink-0"
          @click="openApprove"
        >
          Approve Application
        </button>
      </div>
    </div>

    <div
      v-else-if="notFound"
      class="bg-white border border-neutral-200 p-8 text-center text-xs text-neutral-500 rounded-xl shadow-card"
    >
      <p class="font-semibold text-neutral-900">Application Not Found</p>
      <p class="mt-1">No driver matches ID {{ applicationId }}.</p>
      <button
        type="button"
        class="mt-4 px-3 py-1.5 bg-neutral-900 text-white text-xs font-semibold cursor-pointer press"
        @click="goBack"
      >
        Back
      </button>
    </div>

    <div
      v-else-if="!loaded && !error"
      role="status"
      aria-busy="true"
      class="bg-white border border-neutral-200 p-8 text-center text-xs text-neutral-500 rounded-xl shadow-card"
    >
      Loading application…
    </div>

    <ModalDialog
      :open="Boolean(viewingDoc)"
      :title="viewingDoc?.docType ?? ''"
      :subtitle="application?.applicant"
      size="lg"
      :dismissible="!submitting"
      close-label="Close"
      @update:open="!$event && closeDocument()"
    >
      <div v-if="viewingDoc" class="space-y-4 text-xs">
        <div
          class="bg-neutral-100 border border-neutral-200 p-3 flex flex-col items-center justify-center gap-2 min-h-40 rounded-lg"
        >
          <span v-if="preview.loading.value" class="text-neutral-500">Opening document…</span>
          <div v-else-if="preview.error.value" class="flex flex-col items-center gap-2">
            <span class="text-rose-700">{{ preview.error.value }}</span>
            <button
              type="button"
              class="px-3 py-1 border border-neutral-300 bg-white text-neutral-800 font-semibold cursor-pointer press"
              @click="preview.open(viewingDoc.id)"
            >
              Retry
            </button>
          </div>
          <template v-else-if="preview.url.value">
            <iframe
              v-if="viewingDoc.contentType === 'application/pdf'"
              :src="preview.url.value"
              :title="viewingDoc.docType"
              class="w-full h-80 border border-neutral-200 bg-white rounded-lg"
            />
            <img
              v-else
              :src="preview.url.value"
              :alt="`${viewingDoc.docType} from ${application?.applicant ?? 'the driver'}`"
              class="max-h-80 object-contain border border-neutral-200 bg-white rounded-lg"
            />
            <a
              :href="preview.url.value"
              target="_blank"
              rel="noopener"
              class="text-[11px] font-semibold text-neutral-700 underline"
            >
              Open full size
            </a>
          </template>
        </div>

        <label
          v-if="viewingDoc.status === 'pending' && viewingDoc.needsExpiry && isActiveAccount"
          class="flex flex-col gap-1.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
        >
          <span class="text-[11px] font-semibold uppercase text-neutral-600">Expiry date</span>
          <input
            v-model="viewingExpiry"
            data-test="viewing-expiry"
            type="date"
            required
            :min="minExpiryDate"
            :disabled="submitting"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900 disabled:bg-neutral-100"
          />
          <span v-if="viewingExpiryError" role="alert" class="text-[11px] text-rose-700">
            {{ viewingExpiryError }}
          </span>
          <span v-else class="text-[11px] text-neutral-500">
            Enter the expiry date printed on this document to approve it directly.
          </span>
        </label>
      </div>
      <template v-if="viewingDoc?.status === 'pending'" #footer>
        <div class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            type="button"
            :disabled="submitting"
            class="px-3 py-2 border border-rose-300 text-rose-700 hover:bg-rose-50 disabled:opacity-40 text-xs font-semibold cursor-pointer press"
            @click="viewingDoc && openReject(viewingDoc)"
          >
            Reject
          </button>
          <div class="flex items-center gap-2">
            <button
              type="button"
              :disabled="submitting"
              class="px-3 py-2 border border-neutral-300 text-neutral-700 disabled:opacity-40 text-xs font-semibold cursor-pointer"
              @click="closeDocument"
            >
              Close
            </button>
            <button
              v-if="isActiveAccount"
              type="button"
              :disabled="!canApproveViewingDoc"
              class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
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
              ? 'This approves every pending document. Enter the expiry date printed on each one.'
              : 'This approves the remaining pending documents and verifies the driver.'
          }}
        </p>
        <label v-for="document in pendingWithExpiry" :key="document.id" class="flex flex-col gap-1">
          <span class="font-semibold text-neutral-800">{{ document.docType }} expiry date</span>
          <input
            v-model="expiryDates[document.id]"
            :data-test="`expiry-${document.type}`"
            type="date"
            required
            :min="minExpiryDate"
            :disabled="submitting"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900 disabled:bg-neutral-100"
          />
          <span
            v-if="expiryValidationMessage(expiryDates[document.id] ?? '')"
            role="alert"
            class="text-[11px] text-rose-700"
          >
            {{ expiryValidationMessage(expiryDates[document.id] ?? '') }}
          </span>
        </label>
      </div>
      <template #footer>
        <button
          type="button"
          :disabled="submitting"
          class="px-3 py-2 border border-neutral-300 text-neutral-700 disabled:opacity-40 text-xs font-semibold cursor-pointer"
          @click="closeApprove"
        >
          Cancel
        </button>
        <button
          type="button"
          :disabled="!approvalReady || submitting"
          class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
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
      <div class="space-y-2 text-xs">
        <BaseSelect
          v-model="rejectionGround"
          aria-label="Reason for rejection"
          placeholder="Choose a reason..."
          :disabled="submitting"
          :options="REJECTION_GROUNDS"
        />
        <label
          for="application-rejection-note"
          class="block text-[11px] font-medium text-neutral-700"
        >
          Additional details (optional)
        </label>
        <textarea
          id="application-rejection-note"
          v-model="rejectionNote"
          rows="2"
          maxlength="300"
          :disabled="submitting"
          placeholder="Add details for the driver (optional)"
          class="w-full px-2 py-1.5 border border-neutral-300 rounded-lg bg-white text-neutral-900 disabled:bg-neutral-100"
        />
        <div class="flex items-center justify-between text-[11px] text-neutral-500">
          <span>The driver sees this reason and can upload again.</span>
          <span class="tabular-nums">{{ rejectionNote.length }}/300</span>
        </div>
      </div>
      <template #footer>
        <button
          type="button"
          :disabled="submitting"
          class="px-3 py-2 border border-neutral-300 text-neutral-700 disabled:opacity-40 text-xs font-semibold cursor-pointer"
          @click="closeReject"
        >
          Cancel
        </button>
        <button
          type="button"
          :disabled="!rejectionReason || submitting"
          class="px-4 py-2 bg-rose-600 hover:bg-rose-700 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
          @click="handleReject"
        >
          {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
