<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  ConfirmDialog,
  DataTable,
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
  useUrlQuery,
} from '@/shared'
import { useOperators, type OperatorRecord } from '@/features/users'

const { operators, hasMore, loaded, loading, error, refresh, suspendOperator, reactivateOperator } =
  useOperators()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const searchQuery = useUrlQuery('q', '')
const pendingOperator = ref<OperatorRecord | null>(null)
const statusReason = ref('')
const submitting = ref(false)

const filteredOperators = computed(() => {
  const query = searchQuery.value.trim().toLowerCase()
  if (!query) return operators.value
  return operators.value.filter(
    (operator) =>
      operator.name.toLowerCase().includes(query) ||
      operator.email.toLowerCase().includes(query) ||
      operator.phone.toLowerCase().includes(query),
  )
})

const {
  currentPage,
  itemsPerPage,
  paginatedItems: paginatedOperators,
} = useDataTable(filteredOperators, {
  initialPageSize: 10,
  resetDeps: [searchQuery],
})

function openStatusDialog(operator: OperatorRecord) {
  statusReason.value = ''
  pendingOperator.value = operator
}

async function confirmStatusChange() {
  const target = pendingOperator.value
  if (!target || submitting.value) return
  submitting.value = true
  try {
    const result =
      target.standing === 'Suspended'
        ? await reactivateOperator(target)
        : await suspendOperator(target, statusReason.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast(result.message, target.standing === 'Suspended' ? 'success' : 'warning')
    pendingOperator.value = null
    statusReason.value = ''
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="space-y-5">
    <PageHeader title="Operators" />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="surface-card overflow-hidden">
      <div class="table-toolbar">
        <div class="w-full sm:w-64">
          <SearchField
            v-model="searchQuery"
            placeholder="Search name, email, phone..."
            aria-label="Search operators"
          />
        </div>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the latest {{ operators.length }} operators.
      </p>

      <DataTable :aria-busy="loading && !loaded">
        <thead class="bg-neutral-50/70 text-neutral-500 border-b border-neutral-100 font-medium">
          <tr>
            <th class="py-2.5 px-4">Operator</th>
            <th class="py-2.5 px-4">Phone</th>
            <th class="py-2.5 px-4">Last Active</th>
            <th class="py-2.5 px-4 text-end">Changes Made</th>
            <th class="py-2.5 px-4">Status</th>
            <th class="py-2.5 px-4 text-end"><span class="sr-only">Action</span></th>
          </tr>
        </thead>
        <tbody class="divide-y divide-neutral-100 text-neutral-700">
          <tr
            v-for="operator in paginatedOperators"
            :key="operator.id"
            class="hover:bg-neutral-50/50 align-top"
          >
            <td class="py-3 px-4">
              <div class="font-semibold text-neutral-900">
                {{ operator.name }}
                <span v-if="operator.isYou" class="ms-1 text-[11px] font-medium text-neutral-500">
                  (you)
                </span>
              </div>
              <div class="text-neutral-500">{{ operator.email }}</div>
              <div
                v-if="operator.standing === 'Suspended' && operator.suspensionReason"
                class="mt-1 text-[11px] text-rose-700"
              >
                Suspended {{ formatTimestamp(operator.suspendedAt) }}:
                {{ operator.suspensionReason }}
              </div>
            </td>
            <td data-label="Phone" class="py-3 px-4 tabular-nums whitespace-nowrap">
              {{ operator.phone || '—' }}
            </td>
            <td data-label="Last Active" class="py-3 px-4 whitespace-nowrap">
              {{ operator.lastActiveAt ? formatTimestamp(operator.lastActiveAt) : '—' }}
            </td>
            <td data-label="Changes Made" class="py-3 px-4 text-end tabular-nums">
              {{ operator.actionCount }}
            </td>
            <td data-label="Status" class="py-3 px-4">
              <StatusBadge
                v-if="operator.standing === 'Suspended'"
                label="Suspended"
                tone="danger"
              />
              <span v-else class="text-neutral-600">Active</span>
            </td>
            <td class="py-3 px-4 text-end whitespace-nowrap">
              <button
                v-if="!operator.isYou"
                type="button"
                class="row-action press"
                :class="operator.standing === 'Suspended' ? 'text-emerald-700!' : 'text-rose-700!'"
                @click="openStatusDialog(operator)"
              >
                {{ operator.standing === 'Suspended' ? 'Reactivate' : 'Suspend' }}
              </button>
            </td>
          </tr>
          <EmptyTableRow
            v-if="paginatedOperators.length === 0"
            :colspan="6"
            :loading="!loaded"
            :title="
              !loaded
                ? 'Loading operators…'
                : searchQuery.trim()
                  ? 'No matching operators'
                  : 'No operators yet'
            "
            :description="
              !loaded || searchQuery.trim()
                ? undefined
                : 'Operator accounts appear here once provisioned.'
            "
            :show-reset="Boolean(searchQuery.trim())"
            @reset="searchQuery = ''"
          />
        </tbody>
      </DataTable>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredOperators.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <ConfirmDialog
      v-model:reason="statusReason"
      :open="Boolean(pendingOperator)"
      :submitting="submitting"
      :close-on-confirm="false"
      :title="
        pendingOperator?.standing === 'Suspended' ? 'Reactivate Operator' : 'Suspend Operator'
      "
      :description="
        pendingOperator
          ? pendingOperator.standing === 'Suspended'
            ? `${pendingOperator.name} will be able to sign in again.`
            : `${pendingOperator.name} will be signed out and blocked from signing in.`
          : ''
      "
      :tone="pendingOperator?.standing === 'Suspended' ? 'emerald' : 'rose'"
      :confirm-label="pendingOperator?.standing === 'Suspended' ? 'Reactivate' : 'Suspend'"
      :submitting-label="
        pendingOperator?.standing === 'Suspended' ? 'Reactivating…' : 'Suspending…'
      "
      :require-reason="pendingOperator?.standing !== 'Suspended'"
      reason-label="Suspension Reason"
      reason-placeholder="Why is this operator being suspended?"
      @update:open="!$event && (pendingOperator = null)"
      @confirm="confirmStatusChange"
    />
  </div>
</template>
