<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  SAFETY_CATEGORY_LABELS,
  useSafetyReports,
  type ModerateReportInput,
  type ReportSeverity,
  type ReportStatus,
  type SafetyReportRecord,
} from '@/features/trips'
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
  exportToCsv,
  formatTimestamp,
  useDataTable,
  useToast,
} from '@/shared'

const {
  reports,
  hasMore,
  loaded,
  loading,
  error,
  refresh,
  criticalOpenCount,
  safetySeverityTone,
  safetyStatusTone,
  formatSafetyStatusLabel,
  moderateReport,
} = useSafetyReports()

const searchQuery = ref('')
const severityFilter = ref<'all' | ReportSeverity>('all')
const statusFilter = ref<'all' | ReportStatus>('all')

const inspectedReport = ref<SafetyReportRecord | null>(null)
const draftStatus = ref<ModerateReportInput['status']>('under_review')
const saving = ref(false)
const moderationNote = ref('')
const modalError = ref<string | null>(null)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const filteredReports = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return reports.value.filter((item) => {
    const matchesSeverity = severityFilter.value === 'all' || item.severity === severityFilter.value
    const matchesStatus = statusFilter.value === 'all' || item.status === statusFilter.value
    const matchesSearch =
      !query ||
      item.id.toLowerCase().includes(query) ||
      item.tripId.toLowerCase().includes(query) ||
      item.reporterName.toLowerCase().includes(query) ||
      item.reportedParty.toLowerCase().includes(query) ||
      SAFETY_CATEGORY_LABELS[item.category].toLowerCase().includes(query)
    return matchesSeverity && matchesStatus && matchesSearch
  })
})

const hasActiveFilters = computed(
  () => searchQuery.value !== '' || severityFilter.value !== 'all' || statusFilter.value !== 'all',
)

function resetFilters() {
  searchQuery.value = ''
  severityFilter.value = 'all'
  statusFilter.value = 'all'
}

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedReports,
} = useDataTable(filteredReports, {
  initialPageSize: 10,
  resetDeps: [searchQuery, severityFilter, statusFilter],
})

const formatSeverityLabel = (severity: ReportSeverity): string =>
  severity.charAt(0).toUpperCase() + severity.slice(1)

const openModerationModal = (report: SafetyReportRecord) => {
  inspectedReport.value = report
  draftStatus.value = report.status === 'submitted' ? 'under_review' : report.status
  moderationNote.value = report.moderationNote
  modalError.value = null
}

const closeModerationModal = () => {
  if (saving.value) return
  inspectedReport.value = null
  modalError.value = null
}

const saveModerationDecision = async () => {
  if (!inspectedReport.value || saving.value) return
  const target = inspectedReport.value
  const targetId = target.id
  saving.value = true
  modalError.value = null
  try {
    const result = await moderateReport(target, {
      status: draftStatus.value,
      moderationNote: moderationNote.value,
    })
    if (!result.ok) {
      modalError.value = result.error
      return
    }
    showToast(`${targetId} updated to ${formatSafetyStatusLabel(draftStatus.value)}.`)
    inspectedReport.value = null
    modalError.value = null
  } finally {
    saving.value = false
  }
}

const exportReports = () => {
  if (filteredReports.value.length === 0) {
    showToast('No matching safety reports to export.', 'warning')
    return
  }
  const ok = exportToCsv(
    'safety-reports.csv',
    [
      'Report ID',
      'Submitted',
      'Trip ID',
      'Role',
      'Reporter',
      'Reported Party',
      'Category',
      'Severity',
      'Status',
    ],
    filteredReports.value.map((report) => [
      report.id,
      report.submittedAt,
      report.tripId,
      report.reporterRole,
      report.reporterName,
      report.reportedParty,
      SAFETY_CATEGORY_LABELS[report.category],
      report.severity,
      report.status,
    ]),
  )
  showToast(
    ok ? 'Safety reports exported.' : 'Unable to export safety reports in this browser.',
    ok ? 'success' : 'error',
  )
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Safety Reports"
      description="Reports riders and drivers file about a trip. Open reports come first."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-200 flex flex-col gap-3 md:flex-row md:items-center md:justify-between"
      >
        <div class="w-full md:max-w-sm">
          <SearchField
            v-model="searchQuery"
            placeholder="Search report, trip, person or category..."
            aria-label="Search safety reports"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
          <span
            v-if="criticalOpenCount > 0"
            class="px-2.5 py-1 rounded-lg bg-rose-50 border border-rose-200 text-[11px] font-semibold text-rose-800 tabular-nums"
          >
            Critical: {{ criticalOpenCount }}
          </span>
          <BaseSelect
            v-model="severityFilter"
            aria-label="Filter safety reports by severity"
            :options="[
              { label: 'All Severities', value: 'all' },
              { label: 'Critical', value: 'critical' },
              { label: 'High', value: 'high' },
              { label: 'Standard', value: 'standard' },
            ]"
          />
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter safety reports by status"
            :options="[
              { label: 'All Statuses', value: 'all' },
              { label: 'New', value: 'submitted' },
              { label: 'Under Review', value: 'under_review' },
              { label: 'Resolved', value: 'resolved' },
              { label: 'Dismissed', value: 'dismissed' },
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
          <button
            type="button"
            :disabled="filteredReports.length === 0"
            class="px-3 py-1.5 rounded-lg bg-white border border-neutral-300 text-xs font-medium text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportReports"
          >
            Export
          </button>
        </div>
      </div>

      <div class="overflow-x-auto">
        <table
          class="min-w-[820px] w-full text-left border-collapse"
          :aria-busy="loading && !loaded"
        >
          <thead>
            <tr
              class="border-b border-neutral-200 bg-neutral-50/70 text-[11px] font-semibold uppercase tracking-wider text-neutral-500"
            >
              <th class="py-3 px-4">Report &amp; Trip</th>
              <th class="py-3 px-4">Reporter</th>
              <th class="py-3 px-4">Category &amp; Party</th>
              <th class="py-3 px-4">Severity</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-xs">
            <tr
              v-for="item in paginatedReports"
              :key="item.id"
              class="hover:bg-neutral-50/70 transition-colors"
            >
              <td class="py-3.5 px-4">
                <div class="font-mono font-semibold text-neutral-900">{{ item.id }}</div>
                <div class="text-[11px] text-neutral-500 font-mono">
                  {{ item.tripId }} · {{ formatTimestamp(item.submittedAt) }}
                </div>
              </td>
              <td class="py-3.5 px-4">
                <div class="font-medium text-neutral-900">
                  {{ item.reporterName }}
                  <span class="text-[10px] uppercase font-mono text-neutral-500 ml-1">
                    ({{ item.reporterRole === 'passenger' ? 'rider' : 'driver' }})
                  </span>
                </div>
                <div class="text-[11px] text-neutral-500 font-mono">{{ item.reporterPhone }}</div>
              </td>
              <td class="py-3.5 px-4">
                <div class="font-semibold text-neutral-900">
                  {{ SAFETY_CATEGORY_LABELS[item.category] }}
                </div>
                <div class="text-[11px] text-neutral-600">About {{ item.reportedParty }}</div>
                <div class="text-[11px] text-neutral-500">{{ item.corridor }}</div>
              </td>
              <td class="py-3.5 px-4">
                <StatusBadge
                  :label="formatSeverityLabel(item.severity)"
                  :tone="safetySeverityTone(item.severity)"
                />
              </td>
              <td class="py-3.5 px-4">
                <StatusBadge
                  :label="formatSafetyStatusLabel(item.status)"
                  :tone="safetyStatusTone(item.status)"
                />
              </td>
              <td class="py-3.5 px-4 text-right">
                <button
                  type="button"
                  class="px-3 py-1 rounded-lg bg-neutral-900 text-white text-xs font-medium hover:bg-neutral-800 cursor-pointer press"
                  @click="openModerationModal(item)"
                >
                  Review
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedReports.length === 0"
              :colspan="6"
              :loading="!loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:shield-check'"
              :title="
                !loaded
                  ? 'Loading safety reports…'
                  : hasActiveFilters
                    ? 'No safety reports match these filters'
                    : 'No safety reports filed'
              "
              :description="
                !loaded
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search query, severity, or status filter.'
                    : 'Rider and driver safety incident reports will appear here.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredReports.length"
        :items-per-page="itemsPerPage"
      />
      <p v-if="hasMore" class="px-4 pb-3 text-[11px] text-neutral-500">
        Showing the newest 200 reports.
      </p>
    </div>

    <ModalDialog
      :open="Boolean(inspectedReport)"
      :dismissible="!saving"
      :title="inspectedReport ? `Safety Report · ${inspectedReport.id}` : ''"
      :subtitle="
        inspectedReport
          ? `${SAFETY_CATEGORY_LABELS[inspectedReport.category]} · Trip ${inspectedReport.tripId}`
          : undefined
      "
      size="lg"
      close-label="Close"
      @update:open="(open) => !open && closeModerationModal()"
    >
      <template #header-meta>
        <StatusBadge
          v-if="inspectedReport"
          :label="formatSeverityLabel(inspectedReport.severity)"
          :tone="safetySeverityTone(inspectedReport.severity)"
        />
      </template>

      <div v-if="inspectedReport" class="space-y-3 text-xs">
        <div
          class="grid grid-cols-1 sm:grid-cols-2 gap-3 bg-neutral-50 border border-neutral-200 p-3 rounded-lg"
        >
          <div>
            <div class="text-neutral-500">
              Filed By ({{ inspectedReport.reporterRole === 'passenger' ? 'rider' : 'driver' }})
            </div>
            <div class="font-semibold text-neutral-900 mt-0.5">
              {{ inspectedReport.reporterName }}
            </div>
            <div class="font-mono text-neutral-500">{{ inspectedReport.reporterPhone }}</div>
          </div>
          <div>
            <div class="text-neutral-500">Reported Person</div>
            <div class="font-semibold text-neutral-900 mt-0.5">
              {{ inspectedReport.reportedParty }}
            </div>
            <div class="font-mono text-neutral-500">{{ inspectedReport.reportedPhone }}</div>
          </div>
          <div class="sm:col-span-2">
            <div class="text-neutral-500">Trip</div>
            <div class="text-neutral-800">
              {{ inspectedReport.corridor || inspectedReport.tripId }} · filed
              {{ formatTimestamp(inspectedReport.submittedAt) }}
            </div>
          </div>
        </div>

        <div>
          <div class="text-neutral-500 font-medium mb-1">What Happened</div>
          <div class="border border-neutral-200 bg-white p-3 text-neutral-800 rounded-lg">
            {{ inspectedReport.narrative }}
          </div>
        </div>

        <div v-if="inspectedReport.reviewedAt" class="text-neutral-500">
          Last reviewed by {{ inspectedReport.reviewedBy || 'an admin' }} ·
          {{ formatTimestamp(inspectedReport.reviewedAt) }}
        </div>

        <div>
          <div class="text-xs font-medium text-neutral-700 mb-1">Status</div>
          <BaseSelect
            v-model="draftStatus"
            :disabled="saving"
            aria-label="Updated moderation status"
            :full-width="true"
            :options="[
              { label: 'Under Review', value: 'under_review' },
              { label: 'Resolved', value: 'resolved' },
              { label: 'Dismiss Report', value: 'dismissed' },
            ]"
          />
        </div>

        <div>
          <div class="flex items-center justify-between gap-2 mb-1">
            <label for="safety-moderation-note" class="block text-xs font-medium text-neutral-700">
              Note <span class="font-normal text-neutral-500">(required)</span>
            </label>
            <span class="text-[11px] font-mono tabular-nums text-neutral-500">
              {{ moderationNote.length }}/1000
            </span>
          </div>
          <textarea
            id="safety-moderation-note"
            v-model="moderationNote"
            :disabled="saving"
            required
            :aria-invalid="Boolean(modalError) || undefined"
            :aria-describedby="modalError ? 'safety-modal-error' : undefined"
            rows="3"
            maxlength="1000"
            placeholder="What you checked and what was done"
            class="w-full px-3 py-2 rounded-lg border border-neutral-300 text-xs bg-white text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed"
            @input="modalError = null"
          />
        </div>

        <p
          v-if="modalError"
          id="safety-modal-error"
          role="alert"
          class="text-xs font-medium text-rose-700"
        >
          {{ modalError }}
        </p>
      </div>

      <template #footer>
        <button
          type="button"
          :disabled="saving"
          class="px-3 py-1.5 rounded-lg border border-neutral-200 bg-white text-xs font-medium text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closeModerationModal"
        >
          Cancel
        </button>
        <button
          type="button"
          class="px-3 py-1.5 rounded-lg bg-neutral-900 text-white text-xs font-medium hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          :disabled="saving || !moderationNote.trim()"
          @click="saveModerationDecision"
        >
          {{ saving ? 'Saving…' : 'Save Decision' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
