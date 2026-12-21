<script setup lang="ts">
import { computed, ref } from 'vue'
import { Icon } from '@iconify/vue'
import {
  ConfirmDialog,
  EmptyTableRow,
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  SearchField,
  StatusBadge,
  TablePagination,
  ToastBanner,
  formatTimestamp,
  useDataTable,
  useToast,
} from '@/shared'
import { MIN_PASSWORD_LENGTH } from '@/features/account'
import { useOperators, type OperatorRecord } from '@/features/users'

const {
  operators,
  hasMore,
  loaded,
  loading,
  error,
  refresh,
  addOperator,
  suspendOperator,
  reactivateOperator,
} = useOperators()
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

const emptyNewOperator = () => ({ name: '', email: '', phone: '', password: '' })
const showAddModal = ref(false)
const newOperator = ref(emptyNewOperator())
const showNewPassword = ref(false)
const addError = ref('')
const adding = ref(false)

function openAddModal() {
  newOperator.value = emptyNewOperator()
  showNewPassword.value = false
  addError.value = ''
  showAddModal.value = true
}

function closeAddModal() {
  if (adding.value) return
  showAddModal.value = false
  newOperator.value = emptyNewOperator()
}

async function submitNewOperator() {
  if (adding.value) return
  addError.value = ''
  adding.value = true
  try {
    const result = await addOperator(newOperator.value)
    if (!result.ok) {
      addError.value = result.error
      return
    }
    showAddModal.value = false
    newOperator.value = emptyNewOperator()
    showToast(result.message, 'success')
  } finally {
    adding.value = false
  }
}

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
    >
      <template #actions>
        <button
          type="button"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press"
          @click="openAddModal"
        >
          Add Operator
        </button>
      </template>
    </PageHeader>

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

    <ModalDialog
      :open="showAddModal"
      :dismissible="!adding"
      title="Add Operator"
      size="md"
      close-label="Close"
      @update:open="(open) => !open && closeAddModal()"
    >
      <form id="add-operator-form" class="space-y-3 text-xs" @submit.prevent="submitNewOperator">
        <p class="text-neutral-600">
          They sign in with this email and password. Give them the password in person, then ask them
          to change it on their Profile page.
        </p>
        <div>
          <label for="operator-name" class="block font-semibold text-neutral-700 mb-1">
            Full Name
          </label>
          <input
            id="operator-name"
            v-model="newOperator.name"
            type="text"
            :disabled="adding"
            autocomplete="off"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="addError = ''"
          />
        </div>
        <div>
          <label for="operator-email" class="block font-semibold text-neutral-700 mb-1">
            Email
          </label>
          <input
            id="operator-email"
            v-model="newOperator.email"
            type="email"
            :disabled="adding"
            autocomplete="off"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="addError = ''"
          />
        </div>
        <div>
          <label for="operator-phone" class="block font-semibold text-neutral-700 mb-1">
            Phone
          </label>
          <input
            id="operator-phone"
            v-model="newOperator.phone"
            type="tel"
            :disabled="adding"
            autocomplete="off"
            placeholder="09171234567"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="addError = ''"
          />
        </div>
        <div>
          <div class="flex items-center justify-between mb-1">
            <label for="operator-password" class="block font-semibold text-neutral-700">
              Starting Password (at least {{ MIN_PASSWORD_LENGTH }} characters)
            </label>
            <button
              type="button"
              :disabled="adding"
              :aria-pressed="showNewPassword"
              class="inline-flex items-center gap-1.5 text-[11px] font-medium text-neutral-600 hover:text-neutral-900 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer"
              @click="showNewPassword = !showNewPassword"
            >
              <Icon
                :icon="showNewPassword ? 'lucide:eye-off' : 'lucide:eye'"
                class="text-xs"
                aria-hidden="true"
              />
              <span>{{ showNewPassword ? 'Hide' : 'Show' }}</span>
            </button>
          </div>
          <input
            id="operator-password"
            v-model="newOperator.password"
            :type="showNewPassword ? 'text' : 'password'"
            :disabled="adding"
            autocomplete="new-password"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="addError = ''"
          />
        </div>
        <p v-if="addError" role="alert" class="text-rose-600 font-medium">{{ addError }}</p>
      </form>

      <template #footer>
        <button
          type="button"
          :disabled="adding"
          class="px-4 py-2 bg-white border border-neutral-200 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 rounded-lg disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closeAddModal"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="add-operator-form"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
          :disabled="adding"
        >
          {{ adding ? 'Adding…' : 'Add Operator' }}
        </button>
      </template>
    </ModalDialog>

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
