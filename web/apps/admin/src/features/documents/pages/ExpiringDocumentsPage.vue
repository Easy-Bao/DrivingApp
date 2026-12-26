<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  ConfirmDialog,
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
  type BadgeTone,
} from '@/shared'
import {
  DocumentPreviewPane,
  useDocumentContent,
  useExpiringDocuments,
  type ExpiringDocumentRecord,
  type ExpiryStatus,
} from '@/features/documents'

const VALID_FILTERS = ['ALL', 'CRITICAL', 'Expiring Soon', 'Expired', 'Reminder Sent'] as const

const { expiringDocuments, hasMore, loaded, loading, error, refresh, sendReminder, remindAllDue } =
  useExpiringDocuments()
const preview = useDocumentContent()

const searchQuery = useUrlQuery('q', '')
const statusFilter = useUrlQuery<'ALL' | 'CRITICAL' | ExpiryStatus>('status', 'ALL', (raw) =>
  VALID_FILTERS.includes(raw as (typeof VALID_FILTERS)[number])
    ? (raw as 'ALL' | 'CRITICAL' | ExpiryStatus)
    : 'ALL',
)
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

function openRow(event: Event, record: ExpiringDocumentRecord) {
  if (isInteractiveTarget(event)) return
  openDocument(record)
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
  <div class="space-y-5">
    <PageHeader title="Expiring">
      <template #actions>
        <button
          type="button"
          :disabled="remindingAll || dueCount === 0"
          class="h-8 px-3 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed text-white text-xs font-semibold cursor-pointer press"
          @click="confirmRemindAll = true"
        >
          {{ remindingAll ? 'Sending…' : `Remind All Due (${dueCount})` }}
        </button>
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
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
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the first {{ expiringDocuments.length }} tracked documents.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">ID</th>
            <th class="py-2.5 px-4">Driver</th>
            <th class="py-2.5 px-4">Document</th>
            <th class="py-2.5 px-4">Vehicle</th>
            <th class="py-2.5 px-4">Expiry Date</th>
            <th class="py-2.5 px-4">Status</th>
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
            <td data-label="Expiry Date" class="py-3 px-4 tabular-nums whitespace-nowrap">
              <span
                :class="doc.daysLeft <= 14 ? 'text-rose-700 font-semibold' : 'text-neutral-800'"
              >
                {{ doc.expiresOn }}
              </span>
              <span class="text-[11px] text-neutral-500 ms-1">({{ daysLabel(doc.daysLeft) }})</span>
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="doc.status !== 'Reminder Sent'"
                :label="doc.status"
                :tone="getStatusTone(doc.status)"
              />
              <span v-else class="text-neutral-600">Reminder Sent</span>
              <div v-if="doc.remindedAt" class="text-[11px] text-neutral-500 mt-0.5">
                Reminded {{ formatTimestamp(doc.remindedAt) }}
              </div>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <div class="inline-flex items-center gap-1.5">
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
                  class="row-action press"
                  @click="handleSendReminder(doc)"
                >
                  {{
                    busyId === doc.id ? 'Sending…' : doc.canRemind ? 'Send Reminder' : 'Reminded'
                  }}
                </button>
                <button type="button" class="row-action press gap-1" @click="openDocument(doc)">
                  <span>View</span>
                  <Icon
                    icon="lucide:chevron-right"
                    class="text-xs text-neutral-400"
                    aria-hidden="true"
                  />
                </button>
              </div>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedItems.length === 0"
            :colspan="7"
            :loading="!loaded"
            :title="
              loaded
                ? hasActiveFilters
                  ? 'No matching expiring documents'
                  : 'No documents expiring in the next 60 days'
                : 'Loading documents…'
            "
            :description="
              loaded && !hasActiveFilters
                ? 'Documents nearing expiry appear here automatically.'
                : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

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
      :title="viewingDoc ? `${viewingDoc.docType} ${viewingDoc.ref}` : ''"
      size="lg"
      close-label="Close"
      @update:open="!$event && closeDocument()"
    >
      <template v-if="viewingDoc" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-medium text-neutral-800">{{ viewingDoc.driver }}</span>
          <span class="tabular-nums">Expires {{ viewingDoc.expiresOn }}</span>
        </div>
      </template>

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
