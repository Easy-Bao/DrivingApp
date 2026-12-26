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
  type BadgeTone,
} from '@/shared'
import { DriverCreditHistory, topUpHistoryPathForDriver } from '@/features/credits'
import { useDrivers, type DriverRecord, type DriverStatus } from '@/features/users'

const VALID_STATUSES: readonly ('ALL' | DriverStatus)[] = [
  'ALL',
  'Active',
  'Unverified',
  'Suspended',
]

const searchQuery = useUrlQuery('q', '')
const {
  drivers,
  canLoadMore,
  loadingMore,
  loadMoreError,
  searching,
  loaded,
  loading,
  error,
  refresh,
  loadMore,
  suspendDriver,
  reactivateDriver,
} = useDrivers({ search: searchQuery })
const submitting = ref(false)

const statusFilter = useUrlQuery<'ALL' | DriverStatus>('status', 'ALL', (raw) =>
  VALID_STATUSES.includes(raw as 'ALL' | DriverStatus) ? (raw as 'ALL' | DriverStatus) : 'ALL',
)
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')
const inspectedDriver = ref<DriverRecord | null>(null)
const pendingStatusDriver = ref<DriverRecord | null>(null)
const statusReason = ref('')

const filteredDrivers = computed(() =>
  statusFilter.value === 'ALL'
    ? drivers.value
    : drivers.value.filter((driver) => driver.status === statusFilter.value),
)

const hasActiveFilters = computed(() =>
  Boolean(searchQuery.value.trim() || statusFilter.value !== 'ALL'),
)

const { currentPage, itemsPerPage, paginatedItems, toggleSort, getSortDirection } = useDataTable(
  filteredDrivers,
  {
    initialPageSize: 10,
    resetDeps: [searchQuery, statusFilter],
    sortAccessors: {
      name: (driver) => driver.name,
      trips: (driver) => driver.trips,
      rating: (driver) => driver.rating,
      wallet: (driver) => driver.walletBalanceCentavos,
    },
  },
)

function resetFilters() {
  searchQuery.value = ''
  statusFilter.value = 'ALL'
}

function statusTone(status: DriverStatus): BadgeTone {
  if (status === 'Active') return 'success'
  if (status === 'Unverified') return 'warning'
  return 'danger'
}

function openDriverRow(event: Event, driver: DriverRecord) {
  if (isInteractiveTarget(event)) return
  inspectedDriver.value = driver
}

function openStatusDialog(driver: DriverRecord) {
  statusReason.value = ''
  pendingStatusDriver.value = driver
}

async function confirmStatusUpdate() {
  const target = pendingStatusDriver.value
  if (!target || submitting.value) return

  submitting.value = true
  try {
    const result =
      target.status === 'Suspended'
        ? await reactivateDriver(target)
        : await suspendDriver(target, statusReason.value)

    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }

    showToast(result.message, target.status === 'Suspended' ? 'success' : 'warning')
    pendingStatusDriver.value = null
    statusReason.value = ''
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Drivers" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="flex flex-col sm:flex-row items-stretch sm:items-center gap-2">
          <div class="w-full sm:w-64">
            <SearchField
              v-model="searchQuery"
              placeholder="Search name, email, plate..."
              aria-label="Search drivers"
            />
          </div>
          <BaseSelect
            v-model="statusFilter"
            aria-label="Filter drivers by status"
            :options="[
              { label: 'All Statuses', value: 'ALL' },
              { label: 'Active', value: 'Active' },
              { label: 'Unverified', value: 'Unverified' },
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
              label="Driver"
              :direction="getSortDirection('name')"
              @sort="toggleSort('name')"
            />
            <th class="py-2.5 px-4">Vehicle &amp; Plate</th>
            <th class="py-2.5 px-4">Online</th>
            <SortableHeader
              label="Trips"
              align="end"
              :direction="getSortDirection('trips')"
              @sort="toggleSort('trips')"
            />
            <SortableHeader
              label="Rating"
              :direction="getSortDirection('rating')"
              @sort="toggleSort('rating')"
            />
            <SortableHeader
              label="Wallet"
              align="end"
              :direction="getSortDirection('wallet')"
              @sort="toggleSort('wallet')"
            />
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr
            v-for="driver in paginatedItems"
            :key="driver.id"
            class="hover:bg-neutral-50/70 transition-colors cursor-pointer"
            @click="openDriverRow($event, driver)"
          >
            <td class="py-3 px-4 font-mono font-semibold text-neutral-900 whitespace-nowrap">
              {{ driver.id }}
            </td>
            <td data-label="Driver" class="py-3 px-4">
              <div class="font-semibold text-neutral-900">{{ driver.name }}</div>
              <div class="text-[11px] text-neutral-500 tabular-nums">{{ driver.phone }}</div>
            </td>
            <td data-label="Vehicle &amp; Plate" class="py-3 px-4">
              <div class="flex flex-wrap items-center gap-x-2">
                <span class="font-medium text-neutral-800">{{ driver.vehicle || '—' }}</span>
                <span v-if="driver.plate" class="font-mono text-neutral-500">{{
                  driver.plate
                }}</span>
              </div>
            </td>
            <td data-label="Online" class="py-3 px-4 text-neutral-600">
              {{ driver.online ? 'Online' : 'Offline' }}
            </td>
            <td data-label="Trips" class="py-3 px-4 text-end tabular-nums">{{ driver.trips }}</td>
            <td data-label="Rating" class="py-3 px-4 font-semibold text-neutral-900 tabular-nums">
              <span v-if="driver.ratingCount > 0" class="inline-flex items-center gap-1">
                <Icon icon="lucide:star" class="text-xs text-neutral-500" aria-hidden="true" />
                <span>{{ driver.rating.toFixed(2) }}</span>
              </span>
              <span v-else class="font-normal text-neutral-500">No ratings</span>
            </td>
            <td
              data-label="Wallet"
              class="py-3 px-4 text-end font-semibold tabular-nums"
              :class="driver.walletBalanceCentavos < 0 ? 'text-rose-700' : 'text-neutral-900'"
            >
              {{ formatCentavos(driver.walletBalanceCentavos) }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="driver.status !== 'Active'"
                :label="driver.status"
                :tone="statusTone(driver.status)"
              />
              <span v-else class="text-neutral-600">Active</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <div class="inline-flex items-center gap-1.5">
                <button
                  type="button"
                  class="row-action press"
                  :class="driver.status === 'Suspended' ? 'text-emerald-700!' : 'text-rose-700!'"
                  @click="openStatusDialog(driver)"
                >
                  {{ driver.status === 'Suspended' ? 'Reactivate' : 'Suspend' }}
                </button>
                <button
                  type="button"
                  class="row-action press gap-1"
                  @click="inspectedDriver = driver"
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
                ? 'Loading drivers…'
                : hasActiveFilters
                  ? 'No matching drivers'
                  : 'No drivers yet'
            "
            :description="
              !loaded || searching || hasActiveFilters
                ? undefined
                : 'Registered driver accounts appear here.'
            "
            :show-reset="hasActiveFilters"
            @reset="resetFilters"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredDrivers.length"
        :items-per-page="itemsPerPage"
      />
      <LoadMoreFooter
        :can-load-more="canLoadMore"
        :loading="loadingMore"
        :error="loadMoreError"
        :shown-count="drivers.length"
        noun="drivers"
        @load-more="loadMore()"
      />
    </div>

    <ModalDialog
      :open="Boolean(inspectedDriver)"
      :title="inspectedDriver ? inspectedDriver.name : ''"
      size="2xl"
      close-label="Close"
      @update:open="!$event && (inspectedDriver = null)"
    >
      <template v-if="inspectedDriver" #header-meta>
        <StatusBadge
          v-if="inspectedDriver.status !== 'Active'"
          :label="inspectedDriver.status"
          :tone="statusTone(inspectedDriver.status)"
        />
      </template>

      <template v-if="inspectedDriver" #subtitle>
        <div class="flex flex-wrap items-center gap-x-3 gap-y-0.5 text-xs text-neutral-500">
          <span class="font-mono text-neutral-700">{{ inspectedDriver.id }}</span>
          <span>{{ inspectedDriver.email }}</span>
        </div>
      </template>

      <div v-if="inspectedDriver" class="grid items-start gap-5 sm:grid-cols-2">
        <div class="grid grid-cols-2 gap-x-4 gap-y-3 text-xs">
          <div>
            <div class="text-[11px] text-neutral-500">Phone</div>
            <div class="font-semibold text-neutral-900 tabular-nums">
              {{ inspectedDriver.phone }}
            </div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Wallet Balance</div>
            <div
              class="font-semibold tabular-nums"
              :class="
                inspectedDriver.walletBalanceCentavos < 0 ? 'text-rose-700' : 'text-neutral-900'
              "
            >
              {{ formatCentavos(inspectedDriver.walletBalanceCentavos) }}
            </div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Vehicle</div>
            <div class="flex flex-wrap items-center gap-x-2 font-semibold text-neutral-900">
              <span>{{ inspectedDriver.vehicle || '—' }}</span>
              <span v-if="inspectedDriver.plate" class="font-mono font-normal text-neutral-500">
                {{ inspectedDriver.plate }}
              </span>
            </div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Availability</div>
            <div class="font-semibold text-neutral-900">
              {{ inspectedDriver.online ? 'Online' : 'Offline' }}
            </div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Completed Trips</div>
            <div class="font-semibold text-neutral-900 tabular-nums">
              {{ inspectedDriver.trips }}
            </div>
          </div>
          <div>
            <div class="text-[11px] text-neutral-500">Rating</div>
            <div class="font-semibold text-neutral-900 tabular-nums">
              <span v-if="inspectedDriver.ratingCount > 0" class="inline-flex items-center gap-1">
                <Icon icon="lucide:star" class="text-xs text-neutral-500" aria-hidden="true" />
                <span
                  >{{ inspectedDriver.rating.toFixed(2) }} ({{ inspectedDriver.ratingCount }})</span
                >
              </span>
              <span v-else class="font-normal text-neutral-500">No ratings yet</span>
            </div>
          </div>
          <div class="col-span-2">
            <div class="text-[11px] text-neutral-500">Joined</div>
            <div class="text-neutral-800">{{ formatTimestamp(inspectedDriver.joinedAt) }}</div>
          </div>
          <div
            v-if="inspectedDriver.suspensionReason"
            class="col-span-2 p-2.5 bg-rose-50 text-rose-800 rounded-lg"
          >
            <span class="font-semibold">
              Suspended {{ formatTimestamp(inspectedDriver.suspendedAt) }}:
            </span>
            {{ inspectedDriver.suspensionReason }}
          </div>
        </div>

        <DriverCreditHistory
          :key="inspectedDriver.driverId"
          :driver-id="inspectedDriver.driverId"
          class="min-w-0"
        />
      </div>

      <template #footer>
        <div
          v-if="inspectedDriver"
          class="w-full flex flex-wrap items-center justify-between gap-2"
        >
          <div class="flex flex-wrap items-center gap-2">
            <RouterLink
              :to="topUpHistoryPathForDriver(inspectedDriver)"
              class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
              @click="inspectedDriver = null"
            >
              Top-up History
            </RouterLink>
            <RouterLink
              :to="`/users/driver-applications/${inspectedDriver.driverId}`"
              class="h-8 px-3 inline-flex items-center border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-medium rounded-lg press"
              @click="inspectedDriver = null"
            >
              View Application
            </RouterLink>
          </div>
          <button
            type="button"
            class="h-8 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
            @click="inspectedDriver = null"
          >
            Done
          </button>
        </div>
      </template>
    </ModalDialog>

    <ConfirmDialog
      v-model:reason="statusReason"
      :open="Boolean(pendingStatusDriver)"
      :submitting="submitting"
      :close-on-confirm="false"
      :title="pendingStatusDriver?.status === 'Suspended' ? 'Reactivate Driver' : 'Suspend Driver'"
      :description="
        pendingStatusDriver
          ? pendingStatusDriver.status === 'Suspended'
            ? `${pendingStatusDriver.name} (${pendingStatusDriver.id}) will be able to sign in and go online again.`
            : `${pendingStatusDriver.name} (${pendingStatusDriver.id}) will be signed out, taken offline and blocked from signing in.`
          : ''
      "
      :tone="pendingStatusDriver?.status === 'Suspended' ? 'emerald' : 'rose'"
      :confirm-label="
        pendingStatusDriver?.status === 'Suspended' ? 'Reactivate Driver' : 'Suspend Driver'
      "
      :submitting-label="
        pendingStatusDriver?.status === 'Suspended' ? 'Reactivating…' : 'Suspending…'
      "
      :require-reason="pendingStatusDriver?.status !== 'Suspended'"
      reason-label="Suspension Reason"
      reason-placeholder="Why is this driver being suspended?"
      @update:open="!$event && (pendingStatusDriver = null)"
      @confirm="confirmStatusUpdate"
    />
  </div>
</template>
