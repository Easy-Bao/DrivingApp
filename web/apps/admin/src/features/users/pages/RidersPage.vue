<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  BaseSelect,
  ConfirmDialog,
  DataTable,
  EmptyTableRow,
  LoadErrorBanner,
  LoadMoreFooter,
  ModalDialog,
  PageHeader,
  SearchField,
  SortableHeader,
  StatusBadge,
  TablePagination,
  ToastBanner,
  formatCentavos,
  formatTimestamp,
  isInteractiveTarget,
  useDataTable,
  useToast,
  useUrlQuery,
} from '@/shared'
import { useRiders, type RiderRecord, type RiderStanding } from '@/features/users'

const VALID_STANDINGS: readonly ('ALL' | RiderStanding)[] = ['ALL', 'Active', 'Suspended']

const searchQuery = useUrlQuery('q', '')
const {
  riders,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
  suspendRider,
  reactivateRider,
} = useRiders({ search: searchQuery })
const submitting = ref(false)

const standingFilter = useUrlQuery<'ALL' | RiderStanding>('standing', 'ALL', (raw) =>
  VALID_STANDINGS.includes(raw as 'ALL' | RiderStanding) ? (raw as 'ALL' | RiderStanding) : 'ALL',
)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')
const inspectedRider = ref<RiderRecord | null>(null)
const pendingStatusRider = ref<RiderRecord | null>(null)
const statusReason = ref('')

const filteredRiders = computed(() =>
  standingFilter.value === 'ALL'
    ? riders.value
    : riders.value.filter((rider) => rider.standing === standingFilter.value),
)

const hasActiveFilters = computed(() =>
  Boolean(searchQuery.value.trim() || standingFilter.value !== 'ALL'),
)

const { currentPage, itemsPerPage, paginatedItems, toggleSort, getSortDirection } = useDataTable(
  filteredRiders,
  {
    initialPageSize: 10,
    resetDeps: [searchQuery, standingFilter],
    sortAccessors: {
      name: (rider) => rider.name,
      trips: (rider) => rider.totalTrips,
      spend: (rider) => rider.lifetimeSpendCentavos,
      rating: (rider) => rider.rating,
    },
  },
)

function resetFilters() {
  searchQuery.value = ''
  standingFilter.value = 'ALL'
}

function openRiderRow(event: Event, rider: RiderRecord) {
  if (isInteractiveTarget(event)) return
  inspectedRider.value = rider
}

function openStandingDialog(rider: RiderRecord) {
  statusReason.value = ''
  pendingStatusRider.value = rider
}

async function confirmStandingUpdate() {
  const target = pendingStatusRider.value
  if (!target || submitting.value) return

  submitting.value = true
  try {
    const result =
      target.standing === 'Suspended'
        ? await reactivateRider(target)
        : await suspendRider(target, statusReason.value)

    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }

    showToast(result.message, target.standing === 'Suspended' ? 'success' : 'warning')
    pendingStatusRider.value = null
    statusReason.value = ''
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Riders" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search name, phone, email..."
              aria-label="Search riders"
            />
          </div>
          <BaseSelect
            v-model="standingFilter"
            aria-label="Filter riders by standing"
            :options="[
              { label: 'All Statuses', value: 'ALL' },
              { label: 'Active', value: 'Active' },
              { label: 'Suspended', value: 'Suspended' },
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

      <DataTable :aria-busy="searching || (loading && !loaded)">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">ID</th>
            <SortableHeader
              label="Name"
              :direction="getSortDirection('name')"
              @sort="toggleSort('name')"
            />
            <th class="py-2.5 px-4">Phone</th>
            <th class="py-2.5 px-4 text-end">Cancelled</th>
            <SortableHeader
              label="Trips"
              align="end"
              :direction="getSortDirection('trips')"
              @sort="toggleSort('trips')"
            />
            <SortableHeader
              label="Spend"
              align="end"
              :direction="getSortDirection('spend')"
              @sort="toggleSort('spend')"
            />
            <SortableHeader
              label="Rating"
              :direction="getSortDirection('rating')"
              @sort="toggleSort('rating')"
            />
            <th class="py-2.5 px-4">Standing</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr
            v-for="rider in paginatedItems"
            :key="rider.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openRiderRow($event, rider)"
          >
            <td class="py-3 px-4 font-mono font-semibold text-neutral-900 whitespace-nowrap">
              {{ rider.id }}
            </td>
            <td data-label="Name" class="py-3 px-4 font-semibold text-neutral-900">
              {{ rider.name }}
            </td>
            <td data-label="Phone" class="py-3 px-4 tabular-nums">{{ rider.phone }}</td>
            <td data-label="Cancelled" class="py-3 px-4 text-end tabular-nums">
              {{ rider.cancelledTrips }}
            </td>
            <td data-label="Trips" class="py-3 px-4 text-end tabular-nums">
              {{ rider.totalTrips }}
            </td>
            <td
              data-label="Spend"
              class="py-3 px-4 text-end font-semibold text-neutral-900 tabular-nums"
            >
              {{ formatCentavos(rider.lifetimeSpendCentavos) }}
            </td>
            <td data-label="Rating" class="py-3 px-4 font-semibold text-neutral-900 tabular-nums">
              <span v-if="rider.ratingCount > 0" class="inline-flex items-center gap-1">
                <Icon icon="lucide:star" class="text-xs text-neutral-500" aria-hidden="true" />
                <span>{{ rider.rating.toFixed(2) }}</span>
              </span>
              <span v-else class="font-normal text-neutral-500">No ratings</span>
            </td>
            <td data-label="Standing" class="py-3 px-4">
              <StatusBadge v-if="rider.standing === 'Suspended'" label="Suspended" tone="danger" />
              <span v-else class="text-neutral-600">Active</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <div class="inline-flex items-center gap-1.5">
                <button
                  type="button"
                  class="row-action press"
                  :class="rider.standing === 'Suspended' ? 'text-emerald-700!' : 'text-rose-700!'"
                  @click="openStandingDialog(rider)"
                >
                  {{ rider.standing === 'Suspended' ? 'Reinstate' : 'Suspend' }}
                </button>
                <button
                  type="button"
                  class="row-action press gap-1"
                  @click="inspectedRider = rider"
                >
                  <span>Inspect</span>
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
            :colspan="9"
            :loading="!loaded || searching"
            :title="
              !loaded || searching
                ? 'Loading riders…'
                : hasActiveFilters
                  ? 'No matching riders'
                  : 'No riders yet'
            "
            :description="
              !loaded || searching || hasActiveFilters
                ? undefined
                : 'Registered passenger accounts appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredRiders.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="riders.length"
        noun="riders"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(inspectedRider)"
      :title="inspectedRider ? inspectedRider.name : ''"
      size="md"
      close-label="Close"
      @update:open="!$event && (inspectedRider = null)"
    >
      <template v-if="inspectedRider" #header-meta>
        <StatusBadge
          v-if="inspectedRider.standing === 'Suspended'"
          label="Suspended"
          tone="danger"
        />
      </template>

      <template v-if="inspectedRider" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-mono text-neutral-700">{{ inspectedRider.id }}</span>
          <span>{{ inspectedRider.email }}</span>
        </div>
      </template>

      <div v-if="inspectedRider" class="detail-grid text-xs">
        <div>
          <div class="text-[11px] text-neutral-500">Phone</div>
          <div class="font-semibold text-neutral-900 tabular-nums">{{ inspectedRider.phone }}</div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Lifetime Spend</div>
          <div class="font-semibold text-neutral-900 tabular-nums">
            {{ formatCentavos(inspectedRider.lifetimeSpendCentavos) }}
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Completed Trips</div>
          <div class="font-semibold text-neutral-900 tabular-nums">
            {{ inspectedRider.totalTrips }}
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Cancelled Trips</div>
          <div class="font-semibold text-neutral-900 tabular-nums">
            {{ inspectedRider.cancelledTrips }}
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Rating</div>
          <div class="font-semibold text-neutral-900 tabular-nums">
            <span v-if="inspectedRider.ratingCount > 0" class="inline-flex items-center gap-1">
              <Icon icon="lucide:star" class="text-xs text-neutral-500" aria-hidden="true" />
              <span>{{ inspectedRider.rating.toFixed(2) }} ({{ inspectedRider.ratingCount }})</span>
            </span>
            <span v-else class="font-normal text-neutral-500">No ratings yet</span>
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Joined</div>
          <div class="text-neutral-800">{{ formatTimestamp(inspectedRider.joinedAt) }}</div>
        </div>
        <div
          v-if="inspectedRider.suspensionReason"
          class="col-span-2 p-2.5 bg-rose-50 text-rose-800 rounded-lg"
        >
          <span class="font-semibold">
            Suspended {{ formatTimestamp(inspectedRider.suspendedAt) }}:
          </span>
          {{ inspectedRider.suspensionReason }}
        </div>
      </div>

      <template #footer>
        <button
          type="button"
          class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
          @click="inspectedRider = null"
        >
          Done
        </button>
      </template>
    </ModalDialog>

    <ConfirmDialog
      v-model:reason="statusReason"
      :open="Boolean(pendingStatusRider)"
      :submitting="submitting"
      :close-on-confirm="false"
      :title="pendingStatusRider?.standing === 'Suspended' ? 'Reinstate Rider' : 'Suspend Rider'"
      :description="
        pendingStatusRider
          ? pendingStatusRider.standing === 'Suspended'
            ? `${pendingStatusRider.name} will be able to sign in and book rides again.`
            : `${pendingStatusRider.name} (${pendingStatusRider.id}) will be signed out and blocked from signing in.`
          : ''
      "
      :tone="pendingStatusRider?.standing === 'Suspended' ? 'emerald' : 'rose'"
      :confirm-label="
        pendingStatusRider?.standing === 'Suspended' ? 'Reinstate Rider' : 'Suspend Rider'
      "
      :submitting-label="
        pendingStatusRider?.standing === 'Suspended' ? 'Reinstating…' : 'Suspending…'
      "
      :require-reason="pendingStatusRider?.standing !== 'Suspended'"
      reason-label="Suspension Reason"
      reason-placeholder="Why is this rider being suspended?"
      @update:open="!$event && (pendingStatusRider = null)"
      @confirm="confirmStandingUpdate"
    />
  </div>
</template>
