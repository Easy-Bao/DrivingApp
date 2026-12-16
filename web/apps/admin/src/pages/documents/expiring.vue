<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  BaseSelect,
  EmptyTableRow,
  LoadErrorBanner,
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
  useExpiringDocuments,
  type ExpiringDocumentRecord,
  type ExpiryStatus,
} from '@/features/documents'

const { expiringDocuments, loaded, loading, error, refresh, sendReminder, remindAllDue } =
  useExpiringDocuments()

const searchQuery = ref('')
const statusFilter = ref<'ALL' | 'CRITICAL' | ExpiryStatus>('ALL')
const busyId = ref<number | null>(null)
const remindingAll = ref(false)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const filteredExpiring = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return expiringDocuments.value.filter((documentRecord) => {
    if (statusFilter.value === 'CRITICAL' && documentRecord.daysLeft > 14) return false
    if (
      statusFilter.value !== 'ALL' &&
      statusFilter.value !== 'CRITICAL' &&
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

async function handleSendReminder(record: ExpiringDocumentRecord) {
  busyId.value = record.id
  const result = await sendReminder(record)
  busyId.value = null
  if (!result.ok) {
    showToast(result.error, 'error')
    return
  }
  showToast(result.message, 'success')
}

async function handleRemindAll() {
  remindingAll.value = true
  const result = await remindAllDue()
  remindingAll.value = false
  if (!result.ok) {
    showToast(result.error, 'error')
    return
  }
  showToast(result.message, 'success')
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
          class="px-3 py-1.5 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-40 text-white text-xs font-semibold cursor-pointer press"
          @click="handleRemindAll"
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
              { label: 'Critical (<= 14 Days)', value: 'CRITICAL' },
              { label: 'Expiring Soon', value: 'Expiring Soon' },
              { label: 'Expired', value: 'Expired' },
              { label: 'Reminder Sent', value: 'Reminder Sent' },
            ]"
          />
        </div>
        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Tracked: {{ filteredExpiring.length }}
        </span>
      </div>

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
                <div class="font-semibold text-neutral-900">{{ doc.driver }}</div>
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
                <button
                  type="button"
                  :disabled="!doc.canRemind || busyId === doc.id"
                  :title="doc.canRemind ? undefined : 'Reminded in the last 7 days'"
                  class="px-3 py-1.5 border border-neutral-300 bg-white hover:bg-neutral-50 disabled:opacity-40 text-neutral-900 text-xs font-semibold cursor-pointer press"
                  @click="handleSendReminder(doc)"
                >
                  {{ busyId === doc.id ? 'Sending…' : 'Send Reminder' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="7"
              :title="loaded ? 'No documents expiring in the next 60 days' : 'Loading documents…'"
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
  </div>
</template>
