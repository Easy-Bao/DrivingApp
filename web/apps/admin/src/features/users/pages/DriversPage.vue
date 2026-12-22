<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  BaseSelect,
  ConfirmDialog,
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
  useDataTable,
  useToast,
  type BadgeTone,
} from '@/shared'
import { DriverCreditHistory, topUpHistoryPathForDriver } from '@/features/credits'
import { useDrivers, type DriverRecord, type DriverStatus } from '@/features/users'

const searchQuery = ref('')
const {
  drivers,
  hasMore,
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

const statusFilter = ref<'ALL' | DriverStatus>('ALL')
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
    initialPageSize: 8,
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
  <div class="space-y-6">
    <PageHeader
      title="Drivers"
      description="Every driver account with vehicle, trips, rating and wallet balance."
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

        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Drivers: {{ filteredDrivers.length }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <div class="overflow-x-auto">
        <table
          class="w-full min-w-[880px] text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">ID</th>
              <SortableHeader
                label="Driver"
                :direction="getSortDirection('name')"
                @sort="toggleSort('name')"
              />
              <th class="py-3 px-4">Vehicle &amp; Plate</th>
              <th class="py-3 px-4">Online</th>
              <SortableHeader
                label="Trips"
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
                :direction="getSortDirection('wallet')"
                @sort="toggleSort('wallet')"
              />
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="driver in paginatedItems" :key="driver.id" class="hover:bg-neutral-50/50">
              <td class="py-3 px-4 font-mono font-bold text-neutral-900 whitespace-nowrap">
                {{ driver.id }}
              </td>
              <td class="py-3 px-4">
                <div class="font-semibold text-neutral-900">{{ driver.name }}</div>
                <div class="text-[11px] font-mono text-neutral-500">{{ driver.phone }}</div>
              </td>
              <td class="py-3 px-4 font-medium text-neutral-800">
                {{ driver.vehicle || '—' }}
                <span v-if="driver.plate" class="font-mono text-neutral-500"
                  >· {{ driver.plate }}</span
                >
              </td>
              <td class="py-3 px-4 text-neutral-600">{{ driver.online ? 'Online' : 'Offline' }}</td>
              <td class="py-3 px-4 font-mono tabular-nums">{{ driver.trips }}</td>
              <td class="py-3 px-4 font-bold text-neutral-900 tabular-nums">
                <template v-if="driver.ratingCount > 0">★ {{ driver.rating.toFixed(2) }}</template>
                <span v-else class="font-normal text-neutral-500">No ratings</span>
              </td>
              <td
                class="py-3 px-4 font-mono font-semibold tabular-nums"
                :class="driver.walletBalanceCentavos < 0 ? 'text-rose-700' : 'text-neutral-900'"
              >
                {{ formatCentavos(driver.walletBalanceCentavos) }}
              </td>
              <td class="py-3 px-4">
                <StatusBadge :label="driver.status" :tone="statusTone(driver.status)" />
              </td>
              <td class="py-3 px-4 text-right space-x-2 whitespace-nowrap">
                <button
                  type="button"
                  class="text-xs text-neutral-700 hover:text-neutral-900 font-semibold cursor-pointer"
                  @click="inspectedDriver = driver"
                >
                  Inspect
                </button>
                <button
                  type="button"
                  class="text-xs font-medium cursor-pointer"
                  :class="
                    driver.status === 'Suspended'
                      ? 'text-emerald-700 hover:text-emerald-900'
                      : 'text-rose-700 hover:text-rose-900'
                  "
                  @click="openStatusDialog(driver)"
                >
                  {{ driver.status === 'Suspended' ? 'Reactivate' : 'Suspend' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="9"
              :loading="!loaded || searching"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:car'"
              :title="
                !loaded || searching
                  ? 'Loading drivers…'
                  : hasActiveFilters
                    ? 'No matching drivers'
                    : 'No drivers yet'
              "
              :description="
                !loaded || searching
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search query or filters.'
                    : 'Registered driver accounts will appear here automatically.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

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
      :title="inspectedDriver ? `Driver Profile · ${inspectedDriver.id}` : ''"
      :subtitle="inspectedDriver ? `${inspectedDriver.name} · ${inspectedDriver.email}` : undefined"
      size="md"
      close-label="Close"
      @update:open="!$event && (inspectedDriver = null)"
    >
      <template v-if="inspectedDriver" #header-meta>
        <StatusBadge :label="inspectedDriver.status" :tone="statusTone(inspectedDriver.status)" />
      </template>

      <div v-if="inspectedDriver" class="grid grid-cols-2 gap-3 text-xs">
        <div>
          <div class="text-[11px] text-neutral-500">Phone</div>
          <div class="font-mono font-semibold text-neutral-900">{{ inspectedDriver.phone }}</div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Wallet Balance</div>
          <div
            class="font-mono font-bold tabular-nums"
            :class="
              inspectedDriver.walletBalanceCentavos < 0 ? 'text-rose-700' : 'text-neutral-900'
            "
          >
            {{ formatCentavos(inspectedDriver.walletBalanceCentavos) }}
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Vehicle</div>
          <div class="font-semibold text-neutral-900">
            {{ inspectedDriver.vehicle || '—' }}
            <span v-if="inspectedDriver.plate" class="font-mono text-neutral-500">
              · {{ inspectedDriver.plate }}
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
          <div class="font-semibold text-neutral-900 tabular-nums">{{ inspectedDriver.trips }}</div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Rating</div>
          <div class="font-semibold text-neutral-900 tabular-nums">
            {{
              inspectedDriver.ratingCount > 0
                ? `★ ${inspectedDriver.rating.toFixed(2)} (${inspectedDriver.ratingCount})`
                : 'No ratings yet'
            }}
          </div>
        </div>
        <div class="col-span-2">
          <div class="text-[11px] text-neutral-500">Joined</div>
          <div class="text-neutral-800">{{ formatTimestamp(inspectedDriver.joinedAt) }}</div>
        </div>
        <div
          v-if="inspectedDriver.suspensionReason"
          class="col-span-2 p-2.5 bg-rose-50 border border-rose-200 text-rose-800 rounded-lg"
        >
          <span class="font-semibold"
            >Suspended {{ formatTimestamp(inspectedDriver.suspendedAt) }}:</span
          >
          {{ inspectedDriver.suspensionReason }}
        </div>
      </div>

      <DriverCreditHistory
        v-if="inspectedDriver"
        :key="inspectedDriver.driverId"
        :driver-id="inspectedDriver.driverId"
        class="mt-5 pt-4 border-t border-neutral-100"
      />

      <template #footer>
        <div
          v-if="inspectedDriver"
          class="w-full flex flex-wrap items-center justify-between gap-2"
        >
          <div class="flex flex-wrap items-center gap-2">
            <RouterLink
              :to="topUpHistoryPathForDriver(inspectedDriver)"
              class="px-3 py-2 border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
              @click="inspectedDriver = null"
            >
              Top-up History
            </RouterLink>
            <RouterLink
              :to="`/users/driver-applications/${inspectedDriver.driverId}`"
              class="px-3 py-2 border border-neutral-200 bg-white hover:bg-neutral-50 text-neutral-700 text-xs font-semibold rounded-lg press"
              @click="inspectedDriver = null"
            >
              View Application
            </RouterLink>
          </div>
          <button
            type="button"
            class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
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
