<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRouter } from 'vue-router'
import {
  BaseSelect,
  EmptyTableRow,
  LoadErrorBanner,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  formatTimestamp,
  useDataTable,
  type BadgeTone,
} from '@/shared'
import {
  useDriverApplications,
  type ApplicationStatus,
  type DriverApplication,
} from '@/features/users'

const router = useRouter()
const { applications, hasMore, loaded, loading, error, refresh } = useDriverApplications()

const searchQuery = ref('')
const statusFilter = ref<'ALL' | ApplicationStatus>('ALL')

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

const pendingCount = computed(
  () => applications.value.filter((application) => application.status === 'Pending Review').length,
)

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
  if (rejected > 0) return `${uploaded} of ${total} uploaded · ${rejected} rejected`
  if (pending > 0) return `${uploaded} of ${total} uploaded · ${pending} pending`
  if (uploaded < total) return `${uploaded} of ${total} uploaded`
  return `All ${total} uploaded`
}

function navigateToDetails(id: string) {
  void router.push(`/users/driver-applications/${id}`)
}
</script>

<template>
  <div class="space-y-6">
    <PageHeader
      title="Driver Applications"
      description="New drivers and their license, vehicle papers and photos."
    />

    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col lg:flex-row lg:items-center justify-between gap-3"
      >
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
        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold tabular-nums text-neutral-800 self-start lg:self-auto rounded-lg"
        >
          Pending: {{ pendingCount }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the latest {{ applications.length }} applications. Search and filters apply to the
        loaded entries.
      </p>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[840px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">Driver ID</th>
              <th class="py-3 px-4">Applicant</th>
              <th class="py-3 px-4">Signed Up</th>
              <th class="py-3 px-4">Vehicle</th>
              <th class="py-3 px-4">Documents</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr
              v-for="application in paginatedApplications"
              :key="application.id"
              class="hover:bg-neutral-50/50 transition-colors"
            >
              <td class="py-3 px-4 font-mono font-bold text-neutral-900 whitespace-nowrap">
                {{ application.ref }}
              </td>
              <td class="py-3 px-4">
                <span class="font-semibold text-neutral-900 block">{{
                  application.applicant
                }}</span>
                <span class="text-[11px] text-neutral-500 font-mono block">{{
                  application.phone
                }}</span>
                <span
                  v-if="application.email && application.email !== application.applicant"
                  class="text-[11px] text-neutral-500 block break-all"
                >
                  {{ application.email }}
                </span>
              </td>
              <td class="py-3 px-4 whitespace-nowrap text-neutral-600">
                {{ formatTimestamp(application.appliedAt) }}
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">
                  {{ application.vehicleType || '—' }}
                </div>
                <div class="text-[11px] text-neutral-500 font-mono">{{ application.plate }}</div>
              </td>
              <td class="py-3 px-4 tabular-nums text-neutral-700">
                <div>
                  {{ application.approvedCount }} of {{ application.slots.length }} approved
                </div>
                <div class="text-[11px] text-neutral-500">
                  {{ documentProgressDetail(application) }}
                </div>
              </td>
              <td class="py-3 px-4 whitespace-nowrap">
                <StatusBadge
                  :label="application.status"
                  :tone="getStatusTone(application.status)"
                />
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  type="button"
                  class="px-3 py-1.5 rounded-lg font-semibold text-xs transition-colors cursor-pointer press"
                  :class="
                    application.status === 'Pending Review'
                      ? 'bg-neutral-900 hover:bg-neutral-800 text-white'
                      : 'bg-white border border-neutral-300 text-neutral-800 hover:bg-neutral-100'
                  "
                  @click="navigateToDetails(application.id)"
                >
                  {{
                    application.status === 'Pending Review' ? 'Review Application' : 'View Details'
                  }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedApplications.length === 0"
              :colspan="7"
              :loading="!loaded"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:file-check-2'"
              :title="
                loaded
                  ? hasActiveFilters
                    ? 'No matching driver applications'
                    : 'No driver applications yet'
                  : 'Loading applications…'
              "
              :description="
                loaded
                  ? hasActiveFilters
                    ? 'Try adjusting your search query or filters.'
                    : 'New driver sign-ups will appear here automatically.'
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
        :total-items="filteredApplications.length"
        :items-per-page="itemsPerPage"
      />
    </div>
  </div>
</template>
