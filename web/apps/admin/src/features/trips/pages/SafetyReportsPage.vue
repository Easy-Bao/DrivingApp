<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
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
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  ModalDialog,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  exportToCsv,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useToast,
  useUrlQuery,
} from '@/shared'

const VALID_SEVERITIES: readonly ('all' | ReportSeverity)[] = [
  'all',
  'critical',
  'high',
  'standard',
]
const VALID_STATUSES: readonly ('all' | ReportStatus)[] = [
  'all',
  'submitted',
  'under_review',
  'resolved',
  'dismissed',
]

const searchQuery = useUrlQuery('q', '')

const {
  reports,
  canLoadMore,
  loadingMore,
  loadMoreError,
  loadMore,
  loaded,
  loading,
  error,
  refresh,
  safetySeverityTone,
  safetyStatusTone,
  formatSafetyStatusLabel,
  moderateReport,
} = useSafetyReports({ search: searchQuery })

const severityFilter = useUrlQuery<'all' | ReportSeverity>('severity', 'all', (raw) =>
  VALID_SEVERITIES.includes(raw as 'all' | ReportSeverity)
    ? (raw as 'all' | ReportSeverity)
    : 'all',
)
const statusFilter = useUrlQuery<'all' | ReportStatus>('status', 'all', (raw) =>
  VALID_STATUSES.includes(raw as 'all' | ReportStatus) ? (raw as 'all' | ReportStatus) : 'all',
)

const inspectedReport = ref<SafetyReportRecord | null>(null)
const draftStatus = ref<ModerateReportInput['status']>('under_review')
const saving = ref(false)
const moderationNote = ref('')
const noteTouched = ref(false)
const moderationNoteInput = ref<HTMLTextAreaElement | null>(null)
const modalError = ref<string | null>(null)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const noteError = computed(() =>
  noteTouched.value && !moderationNote.value.trim()
    ? 'Enter a note explaining what was checked.'
    : '',
)

const filteredReports = computed(() =>
  reports.value.filter(
    (item) =>
      (severityFilter.value === 'all' || item.severity === severityFilter.value) &&
      (statusFilter.value === 'all' || item.status === statusFilter.value),
  ),
)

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
  noteTouched.value = false
  modalError.value = null
}

function openReportRow(event: Event, report: SafetyReportRecord) {
  if (isInteractiveTarget(event)) return
  openModerationModal(report)
}

const closeModerationModal = () => {
  if (saving.value) return
  inspectedReport.value = null
  noteTouched.value = false
  modalError.value = null
}

const saveModerationDecision = async () => {
  if (!inspectedReport.value || saving.value) return
  noteTouched.value = true
  if (!moderationNote.value.trim()) {
    moderationNoteInput.value?.focus()
    return
  }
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
  <div class="space-y-5">
    <PageHeader title="Safety Reports" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="w-full md:max-w-sm">
          <SearchField
            v-model="searchQuery"
            placeholder="Search report, trip, person or category..."
            aria-label="Search safety reports"
          />
        </div>

        <div class="flex flex-wrap items-center gap-2">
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
            class="h-8 px-3 rounded-lg bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="exportReports"
          >
            Export
          </button>
        </div>
      </div>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Report &amp; Trip</th>
            <th class="py-2.5 px-4">Reporter</th>
            <th class="py-2.5 px-4">Category &amp; Party</th>
            <th class="py-2.5 px-4">Severity</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-xs">
          <tr
            v-for="item in paginatedReports"
            :key="item.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openReportRow($event, item)"
          >
            <td class="py-3 px-4">
              <div class="font-mono font-semibold text-neutral-900">{{ item.id }}</div>
              <div class="flex flex-wrap items-center gap-x-2 text-[11px] text-neutral-500">
                <span class="font-mono">{{ item.tripId }}</span>
                <span>{{ formatTimestamp(item.submittedAt) }}</span>
              </div>
            </td>
            <td data-label="Reporter" class="py-3 px-4">
              <div class="font-medium text-neutral-900">
                {{ item.reporterName }}
                <span class="text-[11px] font-normal text-neutral-500 ms-1">
                  ({{ item.reporterRole === 'passenger' ? 'Rider' : 'Driver' }})
                </span>
              </div>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ item.reporterPhone }}</div>
            </td>
            <td data-label="Category &amp; Party" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">
                {{ SAFETY_CATEGORY_LABELS[item.category] }}
              </div>
              <div class="text-[11px] text-neutral-600">About {{ item.reportedParty }}</div>
              <div class="text-[11px] text-neutral-500">{{ item.corridor }}</div>
            </td>
            <td data-label="Severity" class="py-3 px-4">
              <StatusBadge
                v-if="item.severity !== 'standard'"
                :label="formatSeverityLabel(item.severity)"
                :tone="safetySeverityTone(item.severity)"
              />
              <span v-else class="text-neutral-600">Standard</span>
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="item.status === 'submitted' || item.status === 'under_review'"
                :label="formatSafetyStatusLabel(item.status)"
                :tone="safetyStatusTone(item.status)"
              />
              <span v-else class="text-neutral-600">
                {{ formatSafetyStatusLabel(item.status) }}
              </span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                type="button"
                class="row-action press gap-1"
                @click="openModerationModal(item)"
              >
                <span>Review</span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedReports.length === 0"
            :colspan="6"
            :loading="!loaded"
            :title="
              !loaded
                ? 'Loading safety reports…'
                : hasActiveFilters
                  ? 'No safety reports match these filters'
                  : 'No safety reports filed'
            "
            :description="
              !loaded || hasActiveFilters
                ? undefined
                : 'Rider and driver safety reports appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredReports.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="reports.length"
        noun="reports"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(inspectedReport)"
      :dismissible="!saving"
      :title="inspectedReport ? `Safety Report ${inspectedReport.id}` : ''"
      size="lg"
      close-label="Close"
      @update:open="(open) => !open && closeModerationModal()"
    >
      <template v-if="inspectedReport" #header-meta>
        <StatusBadge
          v-if="inspectedReport.severity !== 'standard'"
          :label="formatSeverityLabel(inspectedReport.severity)"
          :tone="safetySeverityTone(inspectedReport.severity)"
        />
      </template>

      <template v-if="inspectedReport" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-medium text-neutral-800">
            {{ SAFETY_CATEGORY_LABELS[inspectedReport.category] }}
          </span>
          <span class="font-mono">Trip {{ inspectedReport.tripId }}</span>
        </div>
      </template>

      <div v-if="inspectedReport" class="space-y-3 text-xs">
        <div class="grid grid-cols-1 sm:grid-cols-2 gap-3 bg-neutral-50 p-3 rounded-lg">
          <div>
            <div class="text-neutral-500">
              Filed By ({{ inspectedReport.reporterRole === 'passenger' ? 'rider' : 'driver' }})
            </div>
            <div class="font-semibold text-neutral-900 mt-0.5">
              {{ inspectedReport.reporterName }}
            </div>
            <div class="text-neutral-500 tabular-nums">{{ inspectedReport.reporterPhone }}</div>
          </div>
          <div>
            <div class="text-neutral-500">Reported Person</div>
            <div class="font-semibold text-neutral-900 mt-0.5">
              {{ inspectedReport.reportedParty }}
            </div>
            <div class="text-neutral-500 tabular-nums">{{ inspectedReport.reportedPhone }}</div>
          </div>
          <div class="sm:col-span-2">
            <div class="text-neutral-500">Trip</div>
            <div class="flex flex-wrap items-center gap-x-3 text-neutral-800">
              <span>{{ inspectedReport.corridor || inspectedReport.tripId }}</span>
              <span class="text-neutral-500">
                Filed {{ formatTimestamp(inspectedReport.submittedAt) }}
              </span>
            </div>
          </div>
        </div>

        <div>
          <div class="text-neutral-500 font-medium mb-1">What Happened</div>
          <div class="bg-neutral-50 p-3 text-neutral-800 rounded-lg">
            {{ inspectedReport.narrative }}
          </div>
        </div>

        <div v-if="inspectedReport.reviewedAt" class="text-neutral-500">
          Last reviewed by {{ inspectedReport.reviewedBy || 'an admin' }} on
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
            <span class="text-[11px] tabular-nums text-neutral-500">
              {{ moderationNote.length }}/1000
            </span>
          </div>
          <textarea
            id="safety-moderation-note"
            ref="moderationNoteInput"
            v-model="moderationNote"
            :disabled="saving"
            required
            :aria-invalid="Boolean(noteError || modalError) || undefined"
            :aria-describedby="
              noteError
                ? 'safety-moderation-note-error'
                : modalError
                  ? 'safety-modal-error'
                  : undefined
            "
            rows="3"
            maxlength="1000"
            placeholder="What you checked and what was done"
            class="w-full px-3 py-2 rounded-lg border text-xs bg-white text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed"
            :class="
              noteError || modalError
                ? 'border-rose-400 focus:border-rose-700 focus:ring-rose-700'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @input="modalError = null"
            @blur="noteTouched = true"
          />
          <p
            v-if="noteError"
            id="safety-moderation-note-error"
            role="alert"
            class="mt-1 text-[11px] text-rose-700"
          >
            {{ noteError }}
          </p>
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
          class="h-8 px-3 rounded-lg border border-neutral-200 bg-white text-xs font-medium text-neutral-700 hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closeModerationModal"
        >
          Cancel
        </button>
        <button
          type="button"
          class="h-8 px-4 rounded-lg bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          :disabled="saving || !moderationNote.trim()"
          @click="saveModerationDecision"
        >
          {{ saving ? 'Saving…' : 'Save Decision' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
