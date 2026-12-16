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

definePage({
  meta: {
    isDetail: true,
  },
})

const applicationId = useSafeRouteParam('id')
const goBack = useSafeBack('/users/driver-applications')
const {
  application,
  notFound,
  loaded,
  loading,
  error,
  refresh,
  approveApplication,
  rejectDocument,
} = useDriverApplication(applicationId)
const preview = useDocumentContent()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const viewingDoc = ref<ApplicationDocument | null>(null)
const rejectingDoc = ref<ApplicationDocument | null>(null)
const rejectionGround = ref('')
const rejectionNote = ref('')
const showApproveDialog = ref(false)
const expiryDates = reactive<Record<number, string>>({})
const submitting = ref(false)
const minExpiryDate = todayIsoDate()

const pending = computed(() => (application.value ? pendingDocuments(application.value) : []))
const canApprove = computed(
  () =>
    application.value?.status === 'Pending Review' && pending.value.length > 0 && !submitting.value,
)
const approvalReady = computed(() =>
  pending.value.every((document) => !document.needsExpiry || Boolean(expiryDates[document.id])),
)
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

function documentLabel(document: ApplicationDocument | null): string {
  if (!document) return 'Not uploaded'
  if (document.status === 'approved') return 'Approved'
  if (document.status === 'rejected') return 'Rejected'
  return 'Pending Review'
}

function openDocument(document: ApplicationDocument) {
  viewingDoc.value = document
  void preview.open(document.id)
}

function closeDocument() {
  viewingDoc.value = null
  preview.release()
}

function openReject(document: ApplicationDocument) {
  rejectingDoc.value = document
  rejectionGround.value = ''
  rejectionNote.value = ''
}

function openApprove() {
  for (const key of Object.keys(expiryDates)) delete expiryDates[Number(key)]
  showApproveDialog.value = true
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
        <p
          v-if="application.accountStatus !== 'active'"
          class="text-xs font-semibold text-rose-700"
        >
          This account is {{ application.accountStatus }}.
        </p>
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
                  :label="documentLabel(slot.document)"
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
                class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-900 font-semibold cursor-pointer"
                @click="openDocument(slot.document)"
              >
                View
              </button>
              <button
                v-if="slot.document.status === 'pending'"
                type="button"
                class="px-3 py-1.5 border border-rose-300 text-rose-700 hover:bg-rose-50 font-semibold cursor-pointer"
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
          <span v-if="application.status === 'Pending Review'">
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

    <p v-else-if="!loaded && !error" class="text-xs text-neutral-500">Loading application…</p>

    <ModalDialog
      :open="Boolean(viewingDoc)"
      :title="viewingDoc?.docType ?? ''"
      :subtitle="application?.applicant"
      size="lg"
      close-label="Close"
      @update:open="!$event && closeDocument()"
    >
      <div
        v-if="viewingDoc"
        class="bg-neutral-100 border border-neutral-200 p-3 flex flex-col items-center gap-2 min-h-40 rounded-lg text-xs"
      >
        <span v-if="preview.loading.value" class="text-neutral-500">Opening document…</span>
        <span v-else-if="preview.error.value" class="text-rose-700">{{ preview.error.value }}</span>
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
    </ModalDialog>

    <ModalDialog
      :open="showApproveDialog"
      title="Approve application"
      :subtitle="application?.applicant"
      size="md"
      close-label="Cancel"
      @update:open="showApproveDialog = $event"
    >
      <div class="space-y-3 text-xs">
        <p class="text-neutral-700">
          This approves every pending document. Enter the expiry date printed on each one.
        </p>
        <label
          v-for="document in pending.filter((item) => item.needsExpiry)"
          :key="document.id"
          class="flex flex-col gap-1"
        >
          <span class="font-semibold text-neutral-800">{{ document.docType }} expiry date</span>
          <input
            v-model="expiryDates[document.id]"
            :data-test="`expiry-${document.type}`"
            type="date"
            :min="minExpiryDate"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900"
          />
        </label>
      </div>
      <template #footer>
        <button
          type="button"
          class="px-3 py-2 border border-neutral-300 text-neutral-700 text-xs font-semibold cursor-pointer"
          @click="showApproveDialog = false"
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
      close-label="Cancel"
      @update:open="!$event && (rejectingDoc = null)"
    >
      <div class="space-y-2 text-xs">
        <BaseSelect
          v-model="rejectionGround"
          aria-label="Reason for rejection"
          placeholder="Choose a reason..."
          :options="REJECTION_GROUNDS"
        />
        <textarea
          id="application-rejection-note"
          v-model="rejectionNote"
          rows="2"
          maxlength="300"
          placeholder="Add details for the driver (optional)"
          class="w-full px-2 py-1.5 border border-neutral-300 rounded-lg bg-white text-neutral-900"
        />
        <p class="text-[11px] text-neutral-500">
          The driver sees this reason and can upload again.
        </p>
      </div>
      <template #footer>
        <button
          type="button"
          class="px-3 py-2 border border-neutral-300 text-neutral-700 text-xs font-semibold cursor-pointer"
          @click="rejectingDoc = null"
        >
          Cancel
        </button>
        <button
          type="button"
          :disabled="!rejectionReason || submitting"
          class="px-4 py-2 bg-rose-600 hover:bg-rose-700 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer"
          @click="handleReject"
        >
          {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
