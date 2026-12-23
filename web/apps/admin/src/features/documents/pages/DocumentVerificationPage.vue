<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import {
  BaseSelect,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  formatTimestamp,
  parseIsoDateParts,
  todayIsoDate,
  useDataTable,
  useToast,
} from '@/shared'
import {
  DocumentPreviewPane,
  isDocumentExpired,
  rejectionGroundsFor,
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
const minExpiryDate = ref(todayIsoDate())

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

const expiryError = computed(() => {
  if (!reviewedDocument.value?.needsExpiry) return null
  const trimmed = expiresOn.value.trim()
  if (!trimmed) return null
  if (!parseIsoDateParts(trimmed)) return 'Enter a valid expiry date.'
  if (isDocumentExpired(trimmed)) return 'Expiry date cannot be in the past.'
  return null
})

const expiryMissing = computed(
  () => Boolean(reviewedDocument.value?.needsExpiry) && !expiresOn.value.trim(),
)

const canApprove = computed(
  () =>
    checklist.clearScan &&
    checklist.nameMatches &&
    checklist.notEdited &&
    !expiryMissing.value &&
    expiryError.value === null &&
    !submitting.value,
)

const activeRejectionGrounds = computed(() =>
  reviewedDocument.value ? rejectionGroundsFor(reviewedDocument.value.type) : [],
)

const rejectionReason = computed(() =>
  [rejectionGround.value.trim(), rejectionNote.value.trim()].filter(Boolean).join('. '),
)

function resetFilters() {
  searchQuery.value = ''
  docTypeFilter.value = 'ALL'
}

function openReview(doc: DriverDocumentRecord) {
  minExpiryDate.value = todayIsoDate()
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
  if (submitting.value) return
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
      reviewedDocument.value.needsExpiry ? expiresOn.value.trim() : '',
    )
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
    reviewedDocument.value = null
    rejectingMode.value = false
    preview.release()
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
    reviewedDocument.value = null
    rejectingMode.value = false
    preview.release()
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Verification"
      description="Review driver licenses, vehicle papers, vehicle photos and face photos before drivers go online."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div class="table-toolbar">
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
              { label: 'Vehicle Photo', value: 'vehicle_photo' },
              { label: 'Face Photo', value: 'face_photo' },
            ]"
          />
          <button
            v-if="hasActiveFilters"
            type="button"
            class="h-8 px-2.5 rounded-lg text-xs font-medium text-neutral-600 hover:text-neutral-900 hover:bg-neutral-100 cursor-pointer transition-colors"
            @click="resetFilters"
          >
            Reset
          </button>
        </div>

        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Pending Queue: {{ filteredDocs.length }}{{ hasMore && !hasActiveFilters ? '+' : '' }}
        </span>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the oldest {{ pendingDocuments.length }} pending submissions. Search and filters
        apply to the loaded queue.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
          <tr>
            <th class="py-3 px-4">ID</th>
            <th class="py-3 px-4">Driver</th>
            <th class="py-3 px-4">Document</th>
            <th class="py-3 px-4">Vehicle</th>
            <th class="py-3 px-4">Submitted</th>
            <th class="py-3 px-4">Status</th>
            <th class="py-3 px-4 text-end">Action</th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr v-for="doc in paginatedItems" :key="doc.id" class="hover:bg-neutral-50/50">
            <td class="py-3 px-4 font-mono font-bold text-neutral-900 whitespace-nowrap">
              {{ doc.ref }}
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <RouterLink
                :to="`/users/driver-applications/${doc.driverId}`"
                class="inline-flex min-h-6 items-center font-semibold text-neutral-900 hover:underline"
              >
                {{ doc.driver }}
              </RouterLink>
              <div class="text-[11px] font-mono text-neutral-500">{{ doc.driverPhone }}</div>
            </td>
            <td data-label="Document" class="py-3 px-4 font-medium text-neutral-900">
              {{ doc.docType }}
            </td>
            <td data-label="Vehicle" class="py-3 px-4 text-neutral-600">
              {{ doc.vehicle || '—' }}
            </td>
            <td data-label="Submitted" class="py-3 px-4 whitespace-nowrap text-neutral-600">
              {{ formatTimestamp(doc.submittedAt) }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge label="Pending Review" tone="warning" />
            </td>
            <td class="py-3 px-4 text-end">
              <button
                type="button"
                class="px-3 py-1.5 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
                @click="openReview(doc)"
              >
                Review Document
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="7"
            :loading="!loaded"
            :illustration="hasActiveFilters ? 'search' : null"
            :title="
              loaded
                ? hasActiveFilters
                  ? 'No matching documents'
                  : 'No documents awaiting verification'
                : 'Loading documents…'
            "
            :description="
              loaded
                ? hasActiveFilters
                  ? 'Try adjusting your search query or filters.'
                  : 'New uploads will appear here automatically.'
                : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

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
      size="2xl"
      :dismissible="!submitting"
      close-label="Close"
      @update:open="!$event && closeReview()"
    >
      <div v-if="reviewedDocument" class="space-y-4 text-xs">
        <div class="flex flex-wrap items-center justify-between gap-2 text-[11px] text-neutral-500">
          <span>
            {{ reviewedDocument.driverEmail }} ·
            {{ reviewedDocument.vehicle || 'No vehicle' }}
          </span>
          <div class="flex items-center gap-3">
            <span>Submitted {{ formatTimestamp(reviewedDocument.submittedAt) }}</span>
            <RouterLink
              :to="`/users/driver-applications/${reviewedDocument.driverId}`"
              class="inline-flex min-h-6 items-center font-semibold text-neutral-700 hover:text-neutral-950 underline"
            >
              View application
            </RouterLink>
          </div>
        </div>

        <div class="grid items-start gap-4 sm:grid-cols-2">
          <DocumentPreviewPane
            :url="preview.url.value"
            :loading="preview.loading.value"
            :error="preview.error.value"
            :content-type="reviewedDocument.contentType"
            :title="reviewedDocument.docType"
            :alt="`${reviewedDocument.docType} from ${reviewedDocument.driver}`"
            @retry="preview.open(reviewedDocument.id)"
          />

          <div class="min-w-0 space-y-4">
            <div
              v-if="!rejectingMode"
              class="grid gap-2.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
            >
              <label class="flex items-center space-x-2 cursor-pointer">
                <input
                  v-model="checklist.clearScan"
                  type="checkbox"
                  :disabled="submitting"
                  class="accent-neutral-900"
                />
                <span class="text-neutral-800">Clear and readable</span>
              </label>
              <label class="flex items-center space-x-2 cursor-pointer">
                <input
                  v-model="checklist.nameMatches"
                  type="checkbox"
                  :disabled="submitting"
                  class="accent-neutral-900"
                />
                <span class="text-neutral-800">Matches the driver</span>
              </label>
              <label class="flex items-center space-x-2 cursor-pointer">
                <input
                  v-model="checklist.notEdited"
                  type="checkbox"
                  :disabled="submitting"
                  class="accent-neutral-900"
                />
                <span class="text-neutral-800">Original, not edited</span>
              </label>
            </div>

            <label
              v-if="reviewedDocument.needsExpiry && !rejectingMode"
              class="flex flex-col gap-1.5 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
            >
              <span class="text-[11px] font-semibold uppercase text-neutral-600">
                Expiry date (required)
              </span>
              <input
                id="document-expiry"
                v-model="expiresOn"
                type="date"
                required
                :min="minExpiryDate"
                :disabled="submitting"
                class="h-9 px-2.5 border border-neutral-300 rounded-lg bg-white text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-100 disabled:cursor-not-allowed"
              />
              <span v-if="expiryError" role="alert" class="text-[11px] text-rose-700">
                {{ expiryError }}
              </span>
              <span v-else class="text-[11px] text-neutral-500">
                As printed on the document. Drivers can be reminded from the Expiring queue 14 days
                before expiry.
              </span>
            </label>

            <div
              v-if="rejectingMode"
              class="p-3 bg-rose-50 border border-rose-200 space-y-2 rounded-lg"
            >
              <div class="text-[11px] font-semibold uppercase text-rose-900">
                Reason for rejection
              </div>
              <BaseSelect
                v-model="rejectionGround"
                aria-label="Reason for rejection"
                placeholder="Choose a reason..."
                :disabled="submitting"
                :options="activeRejectionGrounds"
              />
              <label for="rejection-note" class="block text-[11px] font-medium text-rose-900">
                Additional details (optional)
              </label>
              <textarea
                id="rejection-note"
                v-model="rejectionNote"
                rows="2"
                maxlength="300"
                :disabled="submitting"
                placeholder="Add details for the driver (optional)"
                class="w-full px-2.5 py-2 border border-rose-200 rounded-lg bg-white text-neutral-900 focus:outline-none focus:border-rose-700 focus:ring-1 focus:ring-rose-700 disabled:bg-neutral-100 disabled:cursor-not-allowed"
              />
              <div class="flex items-center justify-between text-[11px] text-rose-900/80">
                <span>The driver sees this reason on their Documents screen.</span>
                <span class="tabular-nums">{{ rejectionNote.length }}/300</span>
              </div>
            </div>
          </div>
        </div>
      </div>

      <template #footer>
        <div class="w-full flex flex-wrap items-center justify-between gap-2">
          <button
            v-if="!rejectingMode"
            type="button"
            :disabled="submitting"
            class="px-3 py-2 rounded-lg border border-rose-300 bg-white text-rose-700 hover:bg-rose-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
            @click="rejectingMode = true"
          >
            Reject Document
          </button>
          <button
            v-else
            type="button"
            :disabled="submitting"
            class="px-3 py-2 rounded-lg border border-neutral-300 bg-white text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
            @click="rejectingMode = false"
          >
            Back to Approval
          </button>

          <div class="flex items-center gap-2">
            <button
              type="button"
              :disabled="submitting"
              class="px-3 py-2 rounded-lg bg-white border border-neutral-300 hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
              @click="closeReview"
            >
              Cancel
            </button>
            <button
              v-if="rejectingMode"
              type="button"
              :disabled="!rejectionReason || submitting"
              class="px-4 py-2 rounded-lg bg-rose-600 hover:bg-rose-700 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
              @click="rejectReviewedDocument"
            >
              {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
            </button>
            <button
              v-else
              type="button"
              :disabled="!canApprove"
              class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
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
