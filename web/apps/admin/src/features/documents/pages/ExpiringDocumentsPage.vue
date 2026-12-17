<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  BaseSelect,
  ConfirmDialog,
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
  type BadgeTone,
} from '@/shared'
import {
  DocumentPreviewPane,
  useDocumentContent,
  useExpiringDocuments,
  type ExpiringDocumentRecord,
  type ExpiryStatus,
} from '@/features/documents'

const { expiringDocuments, hasMore, loaded, loading, error, refresh, sendReminder, remindAllDue } =
  useExpiringDocuments()
const preview = useDocumentContent()

const searchQuery = ref('')
const statusFilter = ref<'ALL' | 'CRITICAL' | ExpiryStatus>('ALL')
const busyId = ref<number | null>(null)
const remindingAll = ref(false)
const confirmRemindAll = ref(false)
const viewingDoc = ref<ExpiringDocumentRecord | null>(null)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const filteredExpiring = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return expiringDocuments.value.filter((documentRecord) => {
    if (statusFilter.value === 'CRITICAL' && documentRecord.daysLeft > 14) return false
    if (statusFilter.value === 'Reminder Sent' && !documentRecord.remindedRecently) return false
    if (
      statusFilter.value !== 'ALL' &&
      statusFilter.value !== 'CRITICAL' &&
      statusFilter.value !== 'Reminder Sent' &&
      documentRecord.status !== statusFilter.value
    ) {
      return false
    }
    if (!query) return true
    return (
      documentRecord.ref.toLowerCase().includes(query) ||
      documentRecord.driver.toLowerCase().includes(query) ||
      documentRecord.docType.toLowerCase().includes(query) ||
      documentRecord.vehicle.toLowerCase().includes(query)
    )
  })
})

const dueCount = computed(
  () =>
    expiringDocuments.value.filter(
      (documentRecord) => documentRecord.daysLeft <= 14 && documentRecord.canRemind,
    ).length,
)

const hasActiveFilters = computed(() =>
  Boolean(searchQuery.value.trim() || statusFilter.value !== 'ALL'),
)

const { currentPage, itemsPerPage, paginatedItems } = useDataTable(filteredExpiring, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'ALL'
}

function getStatusTone(status: ExpiryStatus): BadgeTone {
  if (status === 'Expired') return 'danger'
  if (status === 'Expiring Soon') return 'warning'
  return 'info'
}

function daysLabel(daysLeft: number): string {
  if (daysLeft < 0) return `${Math.abs(daysLeft)}d ago`
  if (daysLeft === 0) return 'today'
  return `${daysLeft}d`
}

function openDocument(record: ExpiringDocumentRecord) {
  viewingDoc.value = record
  void preview.open(record.id)
}

function closeDocument() {
  viewingDoc.value = null
  preview.release()
}

async function handleSendReminder(record: ExpiringDocumentRecord) {
  busyId.value = record.id
  try {
    const result = await sendReminder(record)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, 'success')
  } finally {
    busyId.value = null
  }
}

async function handleRemindAll() {
  if (remindingAll.value) return
  remindingAll.value = true
  try {
    const result = await remindAllDue()
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    confirmRemindAll.value = false
    showToast(result.message, 'success')
  } finally {
    remindingAll.value = false
  }
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Expiring"
      description="Approved documents that expire within 60 days. Drivers get the reminder in the app."
    >
      <template #actions>
        <button
          type="button"
          :disabled="remindingAll || dueCount === 0"
          class="px-3 py-1.5 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="confirmRemindAll = true"
        >
          {{ remindingAll ? 'Sending…' : `Remind All Due (${dueCount})` }}
        </button>
      </template>
    </PageHeader>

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
              placeholder="Search driver, document, vehicle..."
              aria-label="Search expiring documents"
            />
          </div>
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter expiring documents"
            :options="[
              { label: 'All Statuses', value: 'ALL' },
              { label: 'Critical (≤ 14 Days)', value: 'CRITICAL' },
              { label: 'Expiring Soon', value: 'Expiring Soon' },
              { label: 'Expired', value: 'Expired' },
              { label: 'Reminder Sent', value: 'Reminder Sent' },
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
          Tracked: {{ filteredExpiring.length }}{{ hasMore && !hasActiveFilters ? '+' : '' }}
        </span>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the first {{ expiringDocuments.length }} tracked documents. Remind All Due notifies
        every eligible driver due within 14 days.
      </p>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[780px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">ID</th>
              <th class="py-3 px-4">Driver</th>
              <th class="py-3 px-4">Document</th>
              <th class="py-3 px-4">Vehicle</th>
              <th class="py-3 px-4">Expiry Date</th>
              <th class="py-3 px-4">Status</th>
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
              <td class="py-3 px-4 text-neutral-600">{{ doc.vehicle || '—' }}</td>
              <td class="py-3 px-4 font-mono whitespace-nowrap">
                <span :class="doc.daysLeft <= 14 ? 'text-rose-700 font-bold' : 'text-neutral-800'">
                  {{ doc.expiresOn }}
                </span>
                <span class="text-[11px] text-neutral-500 ml-1"
                  >({{ daysLabel(doc.daysLeft) }})</span
                >
              </td>
              <td class="py-3 px-4">
                <StatusBadge :label="doc.status" :tone="getStatusTone(doc.status)" />
                <div v-if="doc.remindedAt" class="text-[11px] text-neutral-500 mt-1">
                  Reminded {{ formatTimestamp(doc.remindedAt) }}
                </div>
              </td>
              <td class="py-3 px-4 text-right">
                <div class="inline-flex items-center gap-2">
                  <button
                    type="button"
                    class="px-2.5 py-1.5 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-semibold cursor-pointer press"
                    @click="openDocument(doc)"
                  >
                    View
                  </button>
                  <button
                    type="button"
                    :disabled="!doc.canRemind || busyId === doc.id"
                    :title="
                      doc.canRemind
                        ? 'Send renewal reminder'
                        : 'Already reminded within the last 7 days'
                    "
                    :aria-label="
                      doc.canRemind
                        ? `Send reminder to ${doc.driver}`
                        : `${doc.driver} was reminded within the last 7 days`
                    "
                    class="px-3 py-1.5 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-neutral-900 text-xs font-semibold cursor-pointer press"
                    @click="handleSendReminder(doc)"
                  >
                    {{
                      busyId === doc.id ? 'Sending…' : doc.canRemind ? 'Send Reminder' : 'Reminded'
                    }}
                  </button>
                </div>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :loading="!loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:calendar-clock'"
              :title="
                loaded
                  ? hasActiveFilters
                    ? 'No matching expiring documents'
                    : 'No documents expiring in the next 60 days'
                  : 'Loading documents…'
              "
              :description="
                loaded
                  ? hasActiveFilters
                    ? 'Try adjusting your search query or filters.'
                    : 'Documents nearing expiry will appear here automatically.'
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
        :total-items="filteredExpiring.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <ConfirmDialog
      :open="confirmRemindAll"
      :submitting="remindingAll"
      :close-on-confirm="false"
      title="Send expiry reminders?"
      :description="`Send an in-app renewal reminder to all due drivers (${dueCount} shown within 14 days who were not reminded in the last 7 days)?`"
      confirm-label="Send reminders"
      submitting-label="Sending…"
      cancel-label="Cancel"
      @update:open="confirmRemindAll = $event"
      @confirm="handleRemindAll"
      @cancel="confirmRemindAll = false"
    />

    <ModalDialog
      :open="Boolean(viewingDoc)"
      :title="viewingDoc ? `${viewingDoc.docType} · ${viewingDoc.ref}` : ''"
      :subtitle="viewingDoc ? `${viewingDoc.driver} · Expires ${viewingDoc.expiresOn}` : undefined"
      size="lg"
      close-label="Close"
      @update:open="!$event && closeDocument()"
    >
      <DocumentPreviewPane
        v-if="viewingDoc"
        :url="preview.url.value"
        :loading="preview.loading.value"
        :error="preview.error.value"
        :content-type="viewingDoc.contentType"
        :title="viewingDoc.docType"
        :alt="`${viewingDoc.docType} from ${viewingDoc.driver}`"
        @retry="preview.open(viewingDoc.id)"
      />
    </ModalDialog>
  </div>
</template>
