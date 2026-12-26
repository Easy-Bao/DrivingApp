<script setup lang="ts">
import { computed, reactive, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  SearchField,
  TablePagination,
  ToastBanner,
  formatTimestamp,
  isInteractiveTarget,
  parseIsoDateParts,
  todayIsoDate,
  useDataTable,
  useToast,
  useUrlQuery,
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

const searchQuery = useUrlQuery('q', '')
const docTypeFilter = useUrlQuery('type', 'ALL')
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const reviewedDocument = ref<DriverDocumentRecord | null>(null)
const rejectingMode = ref(false)
const rejectionGround = ref('')
const rejectionNote = ref('')
const rejectionTouched = ref(false)
const expiresOn = ref('')
const expiryTouched = ref(false)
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
  if (!trimmed) return expiryTouched.value ? 'Enter the expiry date.' : null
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

const rejectionError = computed(() =>
  rejectionTouched.value && !rejectionReason.value ? 'Choose a reason or add details.' : '',
)

function resetFilters() {
  searchQuery.value = ''
  docTypeFilter.value = 'ALL'
}

function setRejectingMode(next: boolean) {
  rejectingMode.value = next
  rejectionTouched.value = false
}

function openReview(doc: DriverDocumentRecord) {
  minExpiryDate.value = todayIsoDate()
  reviewedDocument.value = doc
  rejectingMode.value = false
  rejectionGround.value = ''
  rejectionNote.value = ''
  rejectionTouched.value = false
  expiresOn.value = ''
  expiryTouched.value = false
  checklist.clearScan = false
  checklist.nameMatches = false
  checklist.notEdited = false
  void preview.open(doc.id)
}

function openRow(event: Event, doc: DriverDocumentRecord) {
  if (isInteractiveTarget(event)) return
  openReview(doc)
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
  <div class="space-y-5">
    <PageHeader title="Verification" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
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
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the oldest {{ pendingDocuments.length }} pending submissions.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">ID</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Document</th>
            <th class="py-2.5 px-4">Vehicle</th>
            <th class="py-2.5 px-4">Submitted</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr
            v-for="doc in paginatedItems"
            :key="doc.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openRow($event, doc)"
          >
            <td class="py-3 px-4 font-mono font-semibold text-neutral-900 whitespace-nowrap">
              {{ doc.ref }}
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <RouterLink
                :to="`/users/driver-applications/${doc.driverId}`"
                class="inline-flex min-h-6 items-center font-semibold text-neutral-900 hover:underline"
              >
                {{ doc.driver }}
              </RouterLink>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ doc.driverPhone }}</div>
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
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button type="button" class="row-action press gap-1" @click="openReview(doc)">
                <span>Review Document</span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="6"
            :loading="!loaded"
            :title="
              loaded
                ? hasActiveFilters
                  ? 'No matching documents'
                  : 'No documents awaiting verification'
                : 'Loading documents…'
            "
            :description="
              loaded && !hasActiveFilters ? 'New driver uploads appear here for review.' : undefined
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
      :title="reviewedDocument ? `Document Review ${reviewedDocument.ref}` : ''"
      size="2xl"
      :dismissible="!submitting"
      close-label="Close"
      @update:open="!$event && closeReview()"
    >
      <template v-if="reviewedDocument" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-medium text-neutral-800">{{ reviewedDocument.driver }}</span>
          <span>{{ reviewedDocument.docType }}</span>
        </div>
      </template>

      <div v-if="reviewedDocument" class="space-y-4 text-xs">
        <div class="flex flex-wrap items-center justify-between gap-2 text-[11px] text-neutral-500">
          <div class="flex flex-wrap items-center gap-x-3">
            <span>{{ reviewedDocument.driverEmail }}</span>
            <span v-if="reviewedDocument.vehicle">{{ reviewedDocument.vehicle }}</span>
          </div>
          <div class="flex items-center gap-3">
            <span>Submitted {{ formatTimestamp(reviewedDocument.submittedAt) }}</span>
            <RouterLink
              :to="`/users/driver-applications/${reviewedDocument.driverId}`"
              class="inline-flex min-h-6 items-center font-medium text-neutral-700 hover:text-neutral-950 underline"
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
            <div v-if="!rejectingMode" class="grid gap-2.5 bg-neutral-50 p-3 rounded-lg">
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
              title="Enter the expiry date printed on the document. Drivers can be reminded 14 days before expiry."
              class="flex flex-col gap-1.5 bg-neutral-50 p-3 rounded-lg"
            >
              <span class="text-xs font-medium text-neutral-700">Expiry date (required)</span>
              <input
                id="document-expiry"
                v-model="expiresOn"
                type="date"
                required
                :min="minExpiryDate"
                :disabled="submitting"
                :aria-invalid="Boolean(expiryError) || undefined"
                :aria-describedby="expiryError ? 'document-expiry-error' : undefined"
                class="h-9 px-2.5 border rounded-lg bg-white text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-100 disabled:cursor-not-allowed"
                :class="
                  expiryError
                    ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
                    : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
                "
                @blur="expiryTouched = true"
              />
              <span
                v-if="expiryError"
                id="document-expiry-error"
                role="alert"
                class="text-[11px] text-rose-700"
              >
                {{ expiryError }}
              </span>
            </label>

            <div v-if="rejectingMode" class="p-3 bg-rose-50 space-y-2 rounded-lg">
              <div class="text-xs font-medium text-rose-900">Reason for rejection</div>
              <BaseSelect
                v-model="rejectionGround"
                aria-label="Reason for rejection"
                placeholder="Choose a reason..."
                :disabled="submitting"
                :options="activeRejectionGrounds"
              />
              <div class="flex items-center justify-between gap-2 pt-0.5">
                <label for="rejection-note" class="block text-[11px] font-medium text-rose-900">
                  Additional details (optional)
                </label>
                <span class="text-[11px] tabular-nums text-rose-900/80">
                  {{ rejectionNote.length }}/300
                </span>
              </div>
              <textarea
                id="rejection-note"
                v-model="rejectionNote"
                rows="2"
                maxlength="300"
                :disabled="submitting"
                :aria-invalid="Boolean(rejectionError) || undefined"
                :aria-describedby="rejectionError ? 'document-rejection-error' : undefined"
                placeholder="Add details for the driver (optional)"
                class="w-full px-2.5 py-2 border rounded-lg bg-white text-neutral-900 focus:outline-none focus:border-rose-700 focus:ring-1 focus:ring-rose-700 disabled:bg-neutral-100 disabled:cursor-not-allowed"
                :class="rejectionError ? 'border-rose-500' : 'border-rose-200'"
                @blur="rejectionTouched = true"
              />
              <p
                v-if="rejectionError"
                id="document-rejection-error"
                role="alert"
                class="text-[11px] text-rose-700"
              >
                {{ rejectionError }}
              </p>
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
            class="h-8 px-3 rounded-lg border border-rose-300 bg-white text-rose-700 hover:bg-rose-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
            @click="setRejectingMode(true)"
          >
            Reject Document
          </button>
          <button
            v-else
            type="button"
            :disabled="submitting"
            class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
            @click="setRejectingMode(false)"
          >
            Back to Approval
          </button>

          <div class="flex items-center gap-2">
            <button
              type="button"
              :disabled="submitting"
              class="h-8 px-3 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
              @click="closeReview"
            >
              Cancel
            </button>
            <button
              v-if="rejectingMode"
              type="button"
              :disabled="!rejectionReason || submitting"
              class="h-8 px-4 rounded-lg bg-rose-600 hover:bg-rose-700 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
              @click="rejectReviewedDocument"
            >
              {{ submitting ? 'Rejecting…' : 'Confirm Rejection' }}
            </button>
            <button
              v-else
              type="button"
              :disabled="!canApprove"
              class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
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
