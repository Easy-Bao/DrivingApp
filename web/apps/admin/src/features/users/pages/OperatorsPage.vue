<script setup lang="ts">
import { computed, ref } from 'vue'
import {
  ConfirmDialog,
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
} from '@/shared'
import { useOperators, type OperatorRecord } from '@/features/users'

const { operators, hasMore, loaded, loading, error, refresh, suspendOperator, reactivateOperator } =
  useOperators()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('info')

const searchQuery = ref('')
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

const activeCount = computed(
  () => operators.value.filter((operator) => operator.standing === 'Active').length,
)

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
  <div class="space-y-6">
    <PageHeader
      title="Operators"
      description="Everyone who can sign in to this console. Suspending an operator signs them out right away."
    />

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <div class="bg-white border border-neutral-200 overflow-hidden rounded-xl shadow-card">
      <div
        class="p-4 border-b border-neutral-100 flex flex-col md:flex-row md:items-center md:justify-between gap-3"
      >
        <div class="w-full sm:w-64">
          <SearchField
            v-model="searchQuery"
            placeholder="Search name, email, phone..."
            aria-label="Search operators"
          />
        </div>
        <span
          class="px-2.5 py-1.5 bg-neutral-50 border border-neutral-300 text-xs font-semibold text-neutral-800 tabular-nums self-start md:self-auto rounded-lg"
        >
          Active: {{ activeCount }} of {{ operators.length }}{{ hasMore ? '+' : '' }}
        </span>
      </div>

      <p
        v-if="hasMore"
        class="px-4 py-2 text-[11px] text-amber-800 bg-amber-50 border-b border-amber-100"
      >
        Showing the latest {{ operators.length }} operators. Search applies to the loaded entries.
      </p>

      <div class="overflow-x-auto">
        <table class="w-full min-w-[760px] text-left text-xs" :aria-busy="loading && !loaded">
          <thead class="bg-neutral-50 text-neutral-500 uppercase border-b border-neutral-100">
            <tr>
              <th class="py-3 px-4">Operator</th>
              <th class="py-3 px-4">Phone</th>
              <th class="py-3 px-4">Last Active</th>
              <th class="py-3 px-4">Changes Made</th>
              <th class="py-3 px-4">Status</th>
              <th class="py-3 px-4 text-right">Action</th>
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
                  <span v-if="operator.isYou" class="ml-1 text-[11px] font-medium text-neutral-500"
                    >(you)</span
                  >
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
              <td class="py-3 px-4 font-mono whitespace-nowrap">{{ operator.phone || '—' }}</td>
              <td class="py-3 px-4 whitespace-nowrap">
                {{ operator.lastActiveAt ? formatTimestamp(operator.lastActiveAt) : '—' }}
              </td>
              <td class="py-3 px-4 font-mono tabular-nums">{{ operator.actionCount }}</td>
              <td class="py-3 px-4">
                <StatusBadge
                  :label="operator.standing"
                  :tone="operator.standing === 'Active' ? 'success' : 'danger'"
                />
              </td>
              <td class="py-3 px-4 text-right whitespace-nowrap">
                <button
                  v-if="!operator.isYou"
                  type="button"
                  class="text-xs font-medium cursor-pointer"
                  :class="
                    operator.standing === 'Suspended'
                      ? 'text-emerald-700 hover:text-emerald-900'
                      : 'text-rose-700 hover:text-rose-900'
                  "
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
              :icon="searchQuery.trim() ? 'lucide:search-x' : 'lucide:shield'"
              :title="
                !loaded
                  ? 'Loading operators…'
                  : searchQuery.trim()
                    ? 'No matching operators'
                    : 'No operators yet'
              "
              :description="
                !loaded
                  ? undefined
                  : searchQuery.trim()
                    ? 'Try adjusting your search query.'
                    : 'Operator accounts appear here once provisioned.'
              "
              :show-reset="Boolean(searchQuery.trim())"
              @reset="searchQuery = ''"
            />
          </tbody>
        </table>
      </div>

      <TablePagination
        v-model:current-page="currentPage"
        :total-items="filteredOperators.length"
        :items-per-page="itemsPerPage"
      />
    </div>

    <p class="text-xs text-neutral-500">
      New operator accounts are created by your technical team.
    </p>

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
