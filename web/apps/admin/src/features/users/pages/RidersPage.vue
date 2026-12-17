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
import { useRiders, type RiderRecord, type RiderStanding } from '@/features/users'

const searchQuery = ref('')
const {
  riders,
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
  suspendRider,
  reactivateRider,
} = useRiders({ search: searchQuery })
const submitting = ref(false)

const standingFilter = ref<'ALL' | RiderStanding>('ALL')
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
    initialPageSize: 8,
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

function standingTone(standing: RiderStanding): BadgeTone {
  return standing === 'Active' ? 'success' : 'danger'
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
  <div class="space-y-6">
    <PageHeader title="Riders" description="Every rider account with trips, spend and rating." />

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
        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Riders: {{ filteredRiders.length }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <div class="overflow-x-auto">
        <table
          class="w-full min-w-[820px] text-left text-xs"
          :aria-busy="searching || (loading && !loaded)"
        >
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">ID</th>
              <SortableHeader
                label="Name"
                :direction="getSortDirection('name')"
                @sort="toggleSort('name')"
              />
              <th class="py-3 px-4">Phone</th>
              <th class="py-3 px-4">Cancelled</th>
              <SortableHeader
                label="Trips"
                :direction="getSortDirection('trips')"
                @sort="toggleSort('trips')"
              />
              <SortableHeader
                label="Spend"
                :direction="getSortDirection('spend')"
                @sort="toggleSort('spend')"
              />
              <SortableHeader
                label="Rating"
                :direction="getSortDirection('rating')"
                @sort="toggleSort('rating')"
              />
              <th class="py-3 px-4">Standing</th>
              <th class="py-3 px-4 text-right">Action</th>
            </tr>
          </thead>
          <tbody class="divide-y divide-neutral-100 text-neutral-700">
            <tr v-for="rider in paginatedItems" :key="rider.id" class="hover:bg-neutral-50/50">
              <td class="py-3 px-4 font-mono font-bold whitespace-nowrap">{{ rider.id }}</td>
              <td class="py-3 px-4 font-semibold text-neutral-900">{{ rider.name }}</td>
              <td class="py-3 px-4 font-mono">{{ rider.phone }}</td>
              <td class="py-3 px-4 font-mono tabular-nums">{{ rider.cancelledTrips }}</td>
              <td class="py-3 px-4 font-mono tabular-nums">{{ rider.totalTrips }}</td>
              <td class="py-3 px-4 font-mono font-semibold text-neutral-900 tabular-nums">
                {{ formatCentavos(rider.lifetimeSpendCentavos) }}
              </td>
              <td class="py-3 px-4 font-bold text-neutral-900 tabular-nums">
                <template v-if="rider.ratingCount > 0">★ {{ rider.rating.toFixed(2) }}</template>
                <span v-else class="font-normal text-neutral-500">No ratings</span>
              </td>
              <td class="py-3 px-4">
                <StatusBadge :label="rider.standing" :tone="standingTone(rider.standing)" />
              </td>
              <td class="py-3 px-4 text-right space-x-2 whitespace-nowrap">
                <button
                  type="button"
                  class="text-xs text-neutral-700 hover:text-neutral-900 font-semibold cursor-pointer"
                  @click="inspectedRider = rider"
                >
                  Inspect
                </button>
                <button
                  type="button"
                  class="text-xs font-medium cursor-pointer"
                  :class="
                    rider.standing === 'Suspended'
                      ? 'text-emerald-700 hover:text-emerald-900'
                      : 'text-rose-700 hover:text-rose-900'
                  "
                  @click="openStandingDialog(rider)"
                >
                  {{ rider.standing === 'Suspended' ? 'Reinstate' : 'Suspend' }}
                </button>
              </td>
            </tr>
            <EmptyTableRow
              v-if="paginatedItems.length === 0"
              :colspan="9"
              :loading="!loaded || searching"
              :icon="hasActiveFilters ? 'lucide:search-x' : 'lucide:users'"
              :title="
                !loaded || searching
                  ? 'Loading riders…'
                  : hasActiveFilters
                    ? 'No matching riders'
                    : 'No riders yet'
              "
              :description="
                !loaded || searching
                  ? undefined
                  : hasActiveFilters
                    ? 'Try adjusting your search query or filters.'
                    : 'Registered passenger accounts will appear here automatically.'
              "
              :show-reset="hasActiveFilters"
              @reset="resetFilters"
            />
          </tbody>
        </table>
      </div>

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
      :title="inspectedRider ? `Rider Details · ${inspectedRider.id}` : ''"
      :subtitle="inspectedRider ? `${inspectedRider.name} · ${inspectedRider.email}` : undefined"
      size="md"
      close-label="Close"
      @update:open="!$event && (inspectedRider = null)"
    >
      <template v-if="inspectedRider" #header-meta>
        <StatusBadge
          :label="inspectedRider.standing"
          :tone="standingTone(inspectedRider.standing)"
        />
      </template>

      <div v-if="inspectedRider" class="grid grid-cols-2 gap-3 text-xs">
        <div>
          <div class="text-[11px] text-neutral-500">Phone</div>
          <div class="font-mono font-semibold text-neutral-900">{{ inspectedRider.phone }}</div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Lifetime Spend</div>
          <div class="font-mono font-bold text-neutral-900 tabular-nums">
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
            {{
              inspectedRider.ratingCount > 0
                ? `★ ${inspectedRider.rating.toFixed(2)} (${inspectedRider.ratingCount})`
                : 'No ratings yet'
            }}
          </div>
        </div>
        <div>
          <div class="text-[11px] text-neutral-500">Joined</div>
          <div class="text-neutral-800">{{ formatTimestamp(inspectedRider.joinedAt) }}</div>
        </div>
        <div
          v-if="inspectedRider.suspensionReason"
          class="col-span-2 p-2.5 bg-rose-50 border border-rose-200 text-rose-800 rounded-lg"
        >
          <span class="font-semibold"
            >Suspended {{ formatTimestamp(inspectedRider.suspendedAt) }}:</span
          >
          {{ inspectedRider.suspensionReason }}
        </div>
      </div>

      <template #footer>
        <button
          type="button"
          class="px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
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
