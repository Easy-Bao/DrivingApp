<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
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
  isInteractiveTarget,
  useDataTable,
  useToast,
  useUrlQuery,
} from '@/shared'
import {
  DocumentPreviewPane,
  useDocumentContent,
  useRejectedDocuments,
  type DriverDocumentRecord,
} from '@/features/documents'

const { rejectedDocuments, hasMore, loaded, loading, error, refresh, reopenDocument } =
  useRejectedDocuments()
const preview = useDocumentContent()

const searchQuery = useUrlQuery('q', '')
const resubmissionFilter = useUrlQuery<'ALL' | 'RESUBMITTED' | 'AWAITING'>(
  'status',
  'ALL',
  (raw) => (raw === 'RESUBMITTED' || raw === 'AWAITING' ? raw : 'ALL'),
)
const reviewedDocument = ref<DriverDocumentRecord | null>(null)
const reopening = ref(false)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const filteredRejected = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return rejectedDocuments.value.filter((documentRecord) => {
    if (resubmissionFilter.value === 'RESUBMITTED' && !documentRecord.replaced) return false
    if (resubmissionFilter.value === 'AWAITING' && documentRecord.replaced) return false
    if (!query) return true
    return (
      documentRecord.ref.toLowerCase().includes(query) ||
      documentRecord.driver.toLowerCase().includes(query) ||
      documentRecord.docType.toLowerCase().includes(query) ||
      documentRecord.rejectionReason.toLowerCase().includes(query)
    )
  })
})

const hasActiveFilters = computed(() =>
  Boolean(searchQuery.value.trim() || resubmissionFilter.value !== 'ALL'),
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredRejected, {
  initialPageSize: 10,
  resetDeps: [searchQuery, resubmissionFilter],
})

function resetFilters() {
  searchQuery.value = ''
  resubmissionFilter.value = 'ALL'
}

function reviewerLabel(doc: DriverDocumentRecord): string {
  return doc.reviewerName || 'Automatic'
}

function isAutomaticInvalidation(doc: DriverDocumentRecord): boolean {
  return !doc.reviewerName
}

function openInspect(doc: DriverDocumentRecord) {
  reviewedDocument.value = doc
  void preview.open(doc.id)
}

function openRow(event: Event, doc: DriverDocumentRecord) {
  if (isInteractiveTarget(event)) return
  openInspect(doc)
}

function closeInspect() {
  if (reopening.value) return
  reviewedDocument.value = null
  preview.release()
}

async function handleReopen(doc: DriverDocumentRecord) {
  if (reopening.value) return
  reopening.value = true
  try {
    const result = await reopenDocument(doc)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
    reviewedDocument.value = null
    preview.release()
  } finally {
    reopening.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Rejected" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search ID, driver, reason..."
              aria-label="Search rejected documents"
            />
          </div>
          <BaseSelect
            v-model="resubmissionFilter"
            aria-label="Filter rejected documents"
            :options="[
              { label: 'All Rejections', value: 'ALL' },
              { label: 'Resubmitted Only', value: 'RESUBMITTED' },
              { label: 'Awaiting Driver Re-upload', value: 'AWAITING' },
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
        Showing the latest {{ rejectedDocuments.length }} rejected uploads.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">ID</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Document</th>
            <th class="py-2.5 px-4">Rejection Reason</th>
            <th class="py-2.5 px-4">Rejected By</th>
            <th class="py-2.5 px-4">Resubmitted</th>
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
            <td
              data-wide
              data-label="Rejection Reason"
              class="py-3 px-4 max-w-xs truncate text-neutral-600"
              :title="doc.rejectionReason"
            >
              {{ doc.rejectionReason }}
            </td>
            <td data-label="Rejected By" class="py-3 px-4">
              <div>{{ reviewerLabel(doc) }}</div>
              <div class="text-[11px] text-neutral-500">
                {{ formatTimestamp(doc.reviewedAt) }}
              </div>
            </td>
            <td data-label="Resubmitted" class="py-3 px-4">
              <StatusBadge v-if="doc.replaced" label="Resubmitted" tone="info" />
              <span v-else class="text-neutral-500">Awaiting Upload</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button type="button" class="row-action press gap-1" @click="openInspect(doc)">
                <span>Inspect</span>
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
            :colspan="7"
            :loading="!loaded"
            :title="
              loaded
                ? hasActiveFilters
                  ? 'No matching rejected documents'
                  : 'No rejected documents'
                : 'Loading documents…'
            "
            :description="
              loaded && !hasActiveFilters
                ? 'Rejected uploads and their reasons appear here.'
                : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredRejected.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <ModalDialog
      :open="Boolean(reviewedDocument)"
      :title="reviewedDocument ? `Rejection Details ${reviewedDocument.ref}` : ''"
      size="lg"
      :dismissible="!reopening"
      close-label="Close"
      @update:open="!$event && closeInspect()"
    >
      <template v-if="reviewedDocument" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-medium text-neutral-800">{{ reviewedDocument.driver }}</span>
          <span>{{ reviewedDocument.docType }}</span>
        </div>
      </template>

      <div v-if="reviewedDocument" class="space-y-3 text-xs">
        <DocumentPreviewPane
          :url="preview.url.value"
          :loading="preview.loading.value"
          :error="preview.error.value"
          :content-type="reviewedDocument.contentType"
          :title="reviewedDocument.docType"
          :alt="`${reviewedDocument.docType} from ${reviewedDocument.driver}`"
          @retry="preview.open(reviewedDocument.id)"
        />
        <div class="p-3 bg-neutral-50 space-y-1 rounded-lg">
          <div class="text-[11px] font-medium text-neutral-500">Rejection Reason</div>
          <p class="text-neutral-900 font-medium">
            {{ reviewedDocument.rejectionReason || 'No reason recorded' }}
          </p>
        </div>
        <div class="grid grid-cols-2 gap-3 bg-neutral-50 p-3 rounded-lg">
          <div>
            <div class="text-[11px] text-neutral-500">Reviewed By</div>
            <div class="font-medium text-neutral-900">{{ reviewerLabel(reviewedDocument) }}</div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Timestamp</div>
            <div class="font-medium text-neutral-900">
              {{ formatTimestamp(reviewedDocument.reviewedAt) }}
            </div>
          </div>
        </div>
        <p v-if="reviewedDocument.replaced" class="text-[11px] text-neutral-600">
          The driver has uploaded a newer copy. Review it from
          <RouterLink
            to="/documents/verification"
            class="font-semibold text-neutral-900 underline hover:text-neutral-700"
            @click="closeInspect"
          >
            Verification
          </RouterLink>
          .
        </p>
        <p
          v-else-if="isAutomaticInvalidation(reviewedDocument)"
          class="text-[11px] text-neutral-500"
        >
          Invalidated automatically when vehicle details changed. The driver must upload updated
          vehicle papers.
        </p>
      </div>

      <template #footer>
        <button
          type="button"
          :disabled="reopening"
          class="h-8 px-3 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-medium cursor-pointer press"
          @click="closeInspect"
        >
          Close
        </button>
        <button
          v-if="
            reviewedDocument &&
            !reviewedDocument.replaced &&
            !isAutomaticInvalidation(reviewedDocument)
          "
          type="button"
          :disabled="reopening"
          class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="handleReopen(reviewedDocument)"
        >
          {{ reopening ? 'Reopening…' : 'Reopen for Verification' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
