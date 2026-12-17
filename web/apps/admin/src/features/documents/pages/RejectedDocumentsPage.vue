<script setup lang="ts">
import { computed, ref } from 'vue'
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
  useDataTable,
  useToast,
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

const searchQuery = ref('')
const resubmissionFilter = ref<'ALL' | 'RESUBMITTED' | 'AWAITING'>('ALL')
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
  <div class="space-y-6">
    <PageHeader
      title="Rejected"
      description="Rejected driver documents and the reason each driver was given."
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
        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Rejected: {{ filteredRejected.length }}{{ hasMore && !hasActiveFilters ? '+' : '' }}
        </span>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the latest {{ rejectedDocuments.length }} rejected uploads. Search and filters apply
        to the loaded list.
      </p>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[820px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">ID</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Document</th>
              <th class="py-3 px-4">Rejection Reason</th>
              <th class="py-3 px-4">Rejected By</th>
              <th class="py-3 px-4">Resubmitted</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="doc in paginatedItems" :key="doc.id" class="hover:bg-neutral-50/50">
              <td class="py-3 px-4 font-mono font-bold text-neutral-900">{{ doc.ref }}</td>
              <td class="py-3 px-4">
                <RouterLink
                  :to="`/users/driver-applications/${doc.driverId}`"
                  class="font-semibold text-neutral-900 hover:underline"
                >
                  {{ doc.driver }}
                </RouterLink>
                <div class="text-[11px] font-mono text-neutral-500">{{ doc.driverPhone }}</div>
              </td>
              <td class="py-3 px-4 font-medium text-neutral-900">{{ doc.docType }}</td>
              <td class="py-3 px-4 max-w-xs truncate text-neutral-600" :title="doc.rejectionReason">
                {{ doc.rejectionReason }}
              </td>
              <td class="py-3 px-4">
                <div>{{ reviewerLabel(doc) }}</div>
                <div class="text-[11px] text-neutral-500">
                  {{ formatTimestamp(doc.reviewedAt) }}
                </div>
              </td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="doc.replaced ? 'Resubmitted' : 'Awaiting Upload'"
                  :tone="doc.replaced ? 'info' : 'neutral'"
                />
              </td>
              <td class="py-3 px-4 text-right">
                <button
                  type="button"
                  class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-900 text-xs font-semibold cursor-pointer press"
                  @click="openInspect(doc)"
                >
                  Inspect
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :loading="!loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:file-x-2'"
              :title="
                loaded
                  ? hasActiveFilters
                    ? 'No matching rejected documents'
                    : 'No rejected documents'
                  : 'Loading documents…'
              "
              :description="
                loaded
                  ? hasActiveFilters
                    ? 'Try adjusting your search query or filters.'
                    : 'Rejected uploads and their reasons will appear here.'
                  : undefined
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredRejected.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <ModalDialog
      :open="Boolean(reviewedDocument)"
      :title="reviewedDocument ? `Rejection Details · ${reviewedDocument.ref}` : ''"
      :subtitle="
        reviewedDocument ? `${reviewedDocument.driver} · ${reviewedDocument.docType}` : undefined
      "
      size="lg"
      :dismissible="!reopening"
      close-label="Close"
      @update:open="!$event && closeInspect()"
    >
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
        <div class="p-3 bg-neutral-50 border border-neutral-200 space-y-1 rounded-lg">
          <div class="text-[11px] font-semibold uppercase text-neutral-500">Rejection Reason</div>
          <p class="text-neutral-900 font-medium">
            {{ reviewedDocument.rejectionReason || 'No reason recorded' }}
          </p>
        </div>
        <div class="grid grid-cols-2 gap-3 bg-neutral-50 border border-neutral-200 p-3 rounded-lg">
          <div>
            <div class="text-[11px] text-neutral-500">Reviewed By</div>
            <div class="font-semibold text-neutral-900">{{ reviewerLabel(reviewedDocument) }}</div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Timestamp</div>
            <div class="font-semibold text-neutral-900">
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
          class="px-3 py-2 rounded-lg bg-white border border-neutral-300 hover:bg-neutral-50 text-neutral-700 disabled:opacity-40 disabled:cursor-not-allowed text-xs font-semibold cursor-pointer press"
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
          class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="handleReopen(reviewedDocument)"
        >
          {{ reopening ? 'Reopening…' : 'Reopen for Verification' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
