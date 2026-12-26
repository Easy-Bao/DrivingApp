<script setup lang="ts">
import { computed } from 'vue'
import { useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useUrlQuery,
  type BadgeTone,
} from '@/shared'
import {
  useDriverApplications,
  type ApplicationStatus,
  type DriverApplication,
} from '@/features/users'

const VALID_STATUSES: readonly ('ALL' | ApplicationStatus)[] = [
  'ALL',
  'Pending Review',
  'Needs Re-upload',
  'Incomplete',
  'Approved',
]

const router = useRouter()
const { applications, hasMore, loaded, loading, error, refresh } = useDriverApplications()

const searchQuery = useUrlQuery('q', '')
const statusFilter = useUrlQuery<'ALL' | ApplicationStatus>('status', 'ALL', (raw) =>
  VALID_STATUSES.includes(raw as 'ALL' | ApplicationStatus)
    ? (raw as 'ALL' | ApplicationStatus)
    : 'ALL',
)

const statusOptions = [
  { label: 'All Statuses', value: 'ALL' },
  { label: 'Pending Review', value: 'Pending Review' },
  { label: 'Needs Re-upload', value: 'Needs Re-upload' },
  { label: 'Incomplete', value: 'Incomplete' },
  { label: 'Approved', value: 'Approved' },
]

const filteredApplications = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  return applications.value.filter((application) => {
    const matchesStatus = statusFilter.value === 'ALL' || application.status === statusFilter.value
    const matchesQuery =
      !query ||
      application.ref.toLowerCase().includes(query) ||
      application.applicant.toLowerCase().includes(query) ||
      application.email.toLowerCase().includes(query) ||
      application.phone.toLowerCase().includes(query) ||
      application.plate.toLowerCase().includes(query) ||
      application.vehicleType.toLowerCase().includes(query)
    return matchesStatus && matchesQuery
  })
})

const hasActiveFilters = computed(
  () => searchQuery.value.trim() !== '' || statusFilter.value !== 'ALL',
)

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedApplications,
} = useDataTable(filteredApplications, {
  initialPageSize: 10,
  resetDeps: [searchQuery, statusFilter],
})

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'ALL'
}

function getStatusTone(status: DriverApplication['status']): BadgeTone {
  if (status === 'Approved') return 'success'
  if (status === 'Needs Re-upload') return 'danger'
  if (status === 'Incomplete') return 'neutral'
  return 'warning'
}

function documentProgressDetail(application: DriverApplication): string {
  const total = application.slots.length
  const uploaded = application.slots.filter((slot) => slot.document !== null).length
  const pending = application.slots.filter((slot) => slot.document?.status === 'pending').length
  const rejected = application.slots.filter((slot) => slot.document?.status === 'rejected').length
  if (rejected > 0) return `${uploaded} of ${total} uploaded, ${rejected} rejected`
  if (pending > 0) return `${uploaded} of ${total} uploaded, ${pending} pending`
  if (uploaded < total) return `${uploaded} of ${total} uploaded`
  return `All ${total} uploaded`
}

function navigateToDetails(id: string) {
  void router.push(`/users/driver-applications/${id}`)
}

function openApplicationRow(event: Event, id: string) {
  if (isInteractiveTarget(event)) return
  navigateToDetails(id)
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Driver Applications" />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="flex flex-wrap items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search name, email, plate..."
              aria-label="Search driver applications"
            />
          </div>
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter applications by status"
            :options="statusOptions"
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
        Showing the latest {{ applications.length }} applications.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Driver ID</th>
            <th class="py-2.5 px-4">Applicant</th>
            <th class="py-2.5 px-4">Signed Up</th>
            <th class="py-2.5 px-4">Vehicle</th>
            <th class="py-2.5 px-4">Documents</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr
            v-for="application in paginatedApplications"
            :key="application.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openApplicationRow($event, application.id)"
          >
            <td class="py-3 px-4 font-mono font-semibold text-neutral-900 whitespace-nowrap">
              {{ application.ref }}
            </td>
            <td data-label="Applicant" class="py-3 px-4">
              <span class="font-semibold text-neutral-900 block">{{ application.applicant }}</span>
              <span class="text-[11px] text-neutral-500 tabular-nums block">{{
                application.phone
              }}</span>
              <span
                v-if="application.email && application.email !== application.applicant"
                class="text-[11px] text-neutral-500 block break-all"
              >
                {{ application.email }}
              </span>
            </td>
            <td data-label="Signed Up" class="py-3 px-4 whitespace-nowrap text-neutral-600">
              {{ formatTimestamp(application.appliedAt) }}
            </td>
            <td data-label="Vehicle" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">
                {{ application.vehicleType || '—' }}
              </div>
              <div class="text-[11px] text-neutral-500 font-mono">{{ application.plate }}</div>
            </td>
            <td data-label="Documents" class="py-3 px-4 tabular-nums text-neutral-700">
              <div>{{ application.approvedCount }} of {{ application.slots.length }} approved</div>
              <div class="text-[11px] text-neutral-500">
                {{ documentProgressDetail(application) }}
              </div>
            </td>
            <td data-label="Status" class="py-3 px-4 whitespace-nowrap">
              <StatusBadge
                v-if="application.status !== 'Approved'"
                :label="application.status"
                :tone="getStatusTone(application.status)"
              />
              <span v-else class="text-neutral-600">Approved</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                type="button"
                class="row-action press gap-1"
                @click="navigateToDetails(application.id)"
              >
                <span>
                  {{
                    application.status === 'Pending Review' ? 'Review Application' : 'View Details'
                  }}
                </span>
                <Icon
                  icon="lucide:chevron-right"
                  class="text-xs text-neutral-400"
                  aria-hidden="true"
                />
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedApplications.length === 0"
            :colspan="7"
            :loading="!loaded"
            :title="
              loaded
                ? hasActiveFilters
                  ? 'No matching driver applications'
                  : 'No driver applications yet'
                : 'Loading applications…'
            "
            :description="
              loaded && !hasActiveFilters ? 'New driver sign-ups appear here.' : undefined
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredApplications.length"
        :items-per-page="itemsPerPage"
      />
    </div>
  </div>
</template>
