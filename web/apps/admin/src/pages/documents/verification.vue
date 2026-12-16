<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import {
  BaseSelect,
  EmptyTableRow,
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  formatTimestamp,
  todayIsoDate,
  useDataTable,
  useToast,
} from '@/shared'
import {
  REJECTION_GROUNDS,
  useDocumentContent,
  useVerificationDocuments,
  type DriverDocumentRecord,
  type VerificationChecklist,
} from '@/features/documents'

const {
  pendingDocuments,
  hasMore,
  loaded,
  loading,
  error,
  refresh,
  verifyDocument,
  rejectDocument,
} = useVerificationDocuments()
const preview = useDocumentContent()

const searchQuery = ref('')
const docTypeFilter = ref('ALL')
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const reviewedDocument = ref<DriverDocumentRecord | null>(null)
const rejectingMode = ref(false)
const rejectionGround = ref('')
const rejectionNote = ref('')
const expiresOn = ref('')
const submitting = ref(false)
const checklist = reactive<VerificationChecklist>({
  clearScan: false,
  nameMatches: false,
  notEdited: false,
})
const minExpiryDate = todayIsoDate()

const filteredDocs = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return pendingDocuments.value.filter((documentRecord) => {
    if (docTypeFilter.value !== 'ALL' && documentRecord.type !== docTypeFilter.value) return false
    if (!query) return true
    return (
      documentRecord.ref.toLowerCase().includes(query) ||
      documentRecord.driver.toLowerCase().includes(query) ||
      documentRecord.driverEmail.toLowerCase().includes(query) ||
      documentRecord.docType.toLowerCase().includes(query) ||
      documentRecord.vehicle.toLowerCase().includes(query)
    )
  })
})

const hasActiveFilters = computed(() =>
  Boolean(searchQuery.value.trim() || docTypeFilter.value !== 'ALL'),
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredDocs, {
  initialPageSize: 10,
  resetDeps: [searchQuery, docTypeFilter],
})

const isPdf = computed(() => reviewedDocument.value?.contentType === 'application/pdf')

const expiryMissing = computed(
  () => Boolean(reviewedDocument.value?.needsExpiry) && !expiresOn.value,
)

const canApprove = computed(
  () =>
    checklist.clearScan &&
    checklist.nameMatches &&
    checklist.notEdited &&
    !expiryMissing.value &&
    !submitting.value,
)

const rejectionReason = computed(() =>
  [rejectionGround.value.trim(), rejectionNote.value.trim()].filter(Boolean).join('. '),
)

function resetFilters() {
  searchQuery.value = ''
  docTypeFilter.value = 'ALL'
}

function openReview(doc: DriverDocumentRecord) {
  reviewedDocument.value = doc
  rejectingMode.value = false
  rejectionGround.value = ''
  rejectionNote.value = ''
  expiresOn.value = ''
  checklist.clearScan = false
  checklist.nameMatches = false
  checklist.notEdited = false
  void preview.open(doc.id)
}

function closeReview() {
  reviewedDocument.value = null
  rejectingMode.value = false
  preview.release()
}

async function approveReviewedDocument() {
  if (!reviewedDocument.value || !canApprove.value) return
  submitting.value = true
  try {
    const result = await verifyDocument(
      reviewedDocument.value,
      reviewedDocument.value.needsExpiry ? expiresOn.value : '',
    )
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
    closeReview()
  } finally {
    submitting.value = false
  }
}

async function rejectReviewedDocument() {
  if (!reviewedDocument.value || !rejectionReason.value || submitting.value) return
  submitting.value = true
  try {
    const result = await rejectDocument(reviewedDocument.value, rejectionReason.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'warning')
    closeReview()
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Verification"
      description="Review driver licenses, vehicle papers and face photos before drivers go online."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col md:flex-row md:items-center md:justify-between gap-3"
      >
        <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search ID, driver, vehicle..."
              aria-label="Search verification queue"
            />
          </div>
          <BaseSelect
            v-model="docTypeFilter"
            aria-label="Filter verification documents"
            :options="[
              { label: 'All Documents', value: 'ALL' },
              { label: 'Driver License', value: 'driver_license' },
              { label: 'Vehicle Papers', value: 'vehicle_registration' },
              { label: 'Face Photo', value: 'face_photo' },
            ]"
          />
        </div>

        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Pending Queue: {{ filteredDocs.length }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[820px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">ID</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Document</th>
              <th class="py-3 px-4">Vehicle</th>
              <th class="py-3 px-4">Submitted</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="doc in paginatedItems" :key="doc.id" class="hover:bg-neutral-50/50">
              <td class="py-3 px-4 font-mono font-bold text-neutral-900">{{ doc.ref }}</td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ doc.driver }}</div>
                <div class="text-[11px] font-mono text-neutral-500">{{ doc.driverPhone }}</div>
              </td>
              <td class="py-3 px-4 font-medium text-neutral-900">{{ doc.docType }}</td>
              <td class="py-3 px-4 text-neutral-600">{{ doc.vehicle || '—' }}</td>
              <td class="py-3 px-4 whitespace-nowrap text-neutral-600">
                {{ formatTimestamp(doc.submittedAt) }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge label="Pending Review" tone="warning" />
              </td>
              <td class="py-3 px-4 text-right">
                <button
                  type="button"
                  class="px-3 py-1.5 bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
                  @click="openReview(doc)"
                >
                  Review Document
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :title="loaded ? 'No documents awaiting verification' : 'Loading documents…'"
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredDocs.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <ModalDialog
      :open="Boolean(reviewedDocument)"
      :title="reviewedDocument ? `Document Review · ${reviewedDocument.ref}` : ''"
      :subtitle="
        reviewedDocument ? `${reviewedDocument.driver} · ${reviewedDocument.docType}` : undefined
      "
      size="lg"
      close-label="Close"
      @update:open="!$event && closeReview()"
    >
      <div v-if="reviewedDocument" class="space-y-4 text-xs">
        <div class="flex flex-wrap items-center justify-between gap-2 text-[11px] text-neutral-500">
          <span
            >{{ reviewedDocument.driverEmail }} ·
            {{ reviewedDocument.vehicle || 'No vehicle' }}</span
          >
          <span>Submitted {{ formatTimestamp(reviewedDocument.submittedAt) }}</span>
        </div>

        <div
          class="bg-neutral-100 border border-neutral-200 p-3 flex flex-col items-center justify-center gap-2 min-h-40 rounded-lg"
        >
          <span v-if="preview.loading.value" class="text-neutral-500">Opening document…</span>
          <span v-else-if="preview.error.value" class="text-rose-700">
            {{ preview.error.value }}
          </span>
          <template v-else-if="preview.url.value">
            <iframe
              v-if="isPdf"
              :src="preview.url.value"
              :title="reviewedDocument.docType"
              class="w-full h-80 border border-neutral-200 bg-white rounded-lg"
            />
            <img
              v-else
              :src="preview.url.value"
              :alt="`${reviewedDocument.docType} from ${reviewedDocument.driver}`"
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

        <div
          class="grid grid-cols-1 sm:grid-cols-3 gap-2.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
        >
          <label class="flex items-center space-x-2 cursor-pointer">
            <input v-model="checklist.clearScan" type="checkbox" class="accent-neutral-900" />
            <span class="text-neutral-800">Clear and readable</span>
          </label>
          <label class="flex items-center space-x-2 cursor-pointer">
            <input v-model="checklist.nameMatches" type="checkbox" class="accent-neutral-900" />
            <span class="text-neutral-800">Matches the driver</span>
          </label>
          <label class="flex items-center space-x-2 cursor-pointer">
            <input v-model="checklist.notEdited" type="checkbox" class="accent-neutral-900" />
            <span class="text-neutral-800">Original, not edited</span>
          </label>
        </div>

        <label
          v-if="reviewedDocument.needsExpiry && !rejectingMode"
          class="flex flex-col gap-1.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
        >
          <span class="text-[11px] font-semibold uppercase text-neutral-600">Expiry date</span>
          <input
            id="document-expiry"
            v-model="expiresOn"
            type="date"
            :min="minExpiryDate"
            class="h-9 px-2 border border-neutral-300 rounded-lg bg-white text-neutral-900"
          />
          <span class="text-[11px] text-neutral-500">
            As printed on the document. Drivers get a reminder 14 days before it.
          </span>
        </label>

        <div
          v-if="rejectingMode"
          class="p-3 bg-rose-50 border border-rose-200 space-y-2 rounded-lg"
        >
          <div class="text-[11px] font-semibold uppercase text-rose-900">Reason for rejection</div>
          <BaseSelect
            v-model="rejectionGround"
            aria-label="Reason for rejection"
            placeholder="Choose a reason..."
            :options="REJECTION_GROUNDS"
          />
          <textarea
            id="rejection-note"
            v-model="rejectionNote"
            rows="2"
            maxlength="300"
            placeholder="Add details for the driver (optional)"
            class="w-full px-2 py-1.5 border border-rose-200 rounded-lg bg-white text-neutral-900"
          />
          <p class="text-[11px] text-rose-900/80">The driver sees this reason.</p>
        </div>
      </div>

      <template #footer>
        <div class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            v-if="!rejectingMode"
            type="button"
            class="px-3 py-2 border border-rose-300 text-rose-700 hover:bg-rose-50 text-xs font-semibold cursor-pointer"
            @click="rejectingMode = true"
          >
            Reject Document
          </button>
          <button
            v-else
            type="button"
            class="px-3 py-2 border border-neutral-300 text-neutral-700 hover:bg-neutral-50 text-xs font-semibold cursor-pointer"
            @click="rejectingMode = false"
          >
            Back to Approval
          </button>

          <div class="flex items-center gap-2">
            <button
              type="button"
              class="px-3 py-2 bg-white border border-neutral-300 text-neutral-700 text-xs font-semibold cursor-pointer press"
              @click="closeReview"
            >
              Cancel
            </button>
            <button
              v-if="rejectingMode"
              type="button"
              :disabled="!rejectionReason || submitting"
              class="px-4 py-2 bg-rose-600 hover:bg-rose-700 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer"
              @click="rejectReviewedDocument"
            >
              {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
            </button>
            <button
              v-else
              type="button"
              :disabled="!canApprove"
              class="px-4 py-2 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
              @click="approveReviewedDocument"
            >
              {{ submitting ? 'Approving…' : 'Approve Document' }}
            </button>
          </div>
        </div>
      </template>
    </ModalDialog>
  </div>
</template>
