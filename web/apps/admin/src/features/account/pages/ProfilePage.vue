<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { signOut, useAuthSession } from '@/core'
import {
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  StatusBadge,
  ToastBanner,
  formatTimestamp,
  getInitials,
  useToast,
} from '@/shared'
import { MIN_PASSWORD_LENGTH, useAccount } from '@/features/account'
import { ROUTE_NAMES } from '@/shared/routing'

const router = useRouter()
const authSession = useAuthSession()
const { account, loading, error, refresh, rename, changePassword } = useAccount()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const fullName = ref(authSession.value.operatorName)
const savingName = ref(false)

watch(
  () => account.value?.name,
  (name) => {
    if (name !== undefined) fullName.value = name
  },
  { immediate: true },
)

const displayName = computed(
  () => account.value?.name || authSession.value.operatorName || authSession.value.operatorEmail,
)
const email = computed(() => account.value?.email || authSession.value.operatorEmail)
const initials = computed(() => getInitials(displayName.value, 'AD'))
const nameChanged = computed(
  () => fullName.value.trim() !== (account.value?.name ?? authSession.value.operatorName).trim(),
)

const showPasswordModal = ref(false)
const currentPassword = ref('')
const newPassword = ref('')
const confirmPassword = ref('')
const passwordError = ref('')
const savingPassword = ref(false)

function lockConsoleSession() {
  void signOut()
  void router.push({ name: ROUTE_NAMES.login, query: { redirect: '/account/profile' } })
}

async function saveName() {
  if (!nameChanged.value || savingName.value) return
  savingName.value = true
  try {
    const result = await rename(fullName.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    showToast('Name saved.')
  } finally {
    savingName.value = false
  }
}

function openPasswordModal() {
  currentPassword.value = ''
  newPassword.value = ''
  confirmPassword.value = ''
  passwordError.value = ''
  showPasswordModal.value = true
}

async function submitPasswordChange() {
  if (savingPassword.value) return
  savingPassword.value = true
  try {
    const result = await changePassword(
      currentPassword.value,
      newPassword.value,
      confirmPassword.value,
    )
    if (!result.ok) {
      passwordError.value = result.error
      return
    }
    showPasswordModal.value = false
    currentPassword.value = ''
    newPassword.value = ''
    confirmPassword.value = ''
    showToast('Password changed. Other devices were signed out.')
  } finally {
    savingPassword.value = false
  }
}
</script>

<template>
  <div class="space-y-6 w-full">
    <PageHeader title="Profile" description="Your account details and password.">
      <template #actions>
        <button
          type="button"
          class="px-4 py-2 bg-white border border-neutral-200 text-xs font-semibold text-neutral-800 hover:bg-neutral-50 rounded-lg cursor-pointer press"
          @click="openPasswordModal"
        >
          Change Password
        </button>
        <button
          type="button"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press"
          @click="lockConsoleSession"
        >
          Lock Session
        </button>
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <form
      class="bg-white border border-neutral-200 p-6 space-y-6 rounded-xl shadow-card"
      @submit.prevent="saveName"
    >
      <div class="flex flex-col sm:flex-row sm:items-center gap-4 border-b border-neutral-100 pb-6">
        <div
          class="w-16 h-16 bg-neutral-900 text-white flex items-center justify-center font-bold text-xl shrink-0 rounded-xl"
        >
          {{ initials }}
        </div>
        <div class="space-y-1">
          <h2 class="text-base font-bold text-neutral-900">{{ displayName }}</h2>
          <p class="text-xs text-neutral-500">{{ email }}</p>
          <StatusBadge label="Admin" tone="success" />
        </div>
      </div>

      <div class="grid grid-cols-1 sm:grid-cols-2 gap-4 text-xs">
        <div>
          <label for="profile-full-name" class="block font-semibold text-neutral-700 mb-1">
            Full Name
          </label>
          <input
            id="profile-full-name"
            v-model="fullName"
            type="text"
            maxlength="100"
            autocomplete="name"
            class="w-full px-3 py-2 bg-white border border-neutral-200 rounded-lg text-xs text-neutral-900 focus:outline-none focus:border-neutral-900"
          />
        </div>
        <div>
          <div class="block font-semibold text-neutral-700 mb-1">Email</div>
          <div
            class="px-3 py-2 bg-neutral-50 border border-neutral-200 rounded-lg text-neutral-700"
          >
            {{ email }}
          </div>
        </div>
        <div>
          <div class="block font-semibold text-neutral-700 mb-1">Phone</div>
          <div
            class="px-3 py-2 bg-neutral-50 border border-neutral-200 rounded-lg font-mono text-neutral-700"
          >
            {{ account?.phone || '—' }}
          </div>
        </div>
        <div>
          <div class="block font-semibold text-neutral-700 mb-1">Member Since</div>
          <div
            class="px-3 py-2 bg-neutral-50 border border-neutral-200 rounded-lg text-neutral-700"
          >
            {{ account?.joined_at ? formatTimestamp(account.joined_at) : '—' }}
          </div>
        </div>
      </div>

      <div
        class="pt-4 border-t border-neutral-100 flex flex-col sm:flex-row sm:items-center justify-between gap-3"
      >
        <p class="text-[11px] text-neutral-500">
          Email and phone are changed by your technical team.
        </p>
        <button
          type="submit"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
          :disabled="!nameChanged || savingName"
        >
          {{ savingName ? 'Saving...' : 'Save Name' }}
        </button>
      </div>
    </form>

    <ModalDialog
      v-model:open="showPasswordModal"
      title="Change Password"
      size="md"
      close-label="Close"
    >
      <form
        id="change-password-form"
        class="space-y-3 text-xs"
        @submit.prevent="submitPasswordChange"
      >
        <div>
          <label for="current-password" class="block font-semibold text-neutral-700 mb-1">
            Current Password
          </label>
          <input
            id="current-password"
            v-model="currentPassword"
            type="password"
            autocomplete="current-password"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900"
          />
        </div>
        <div>
          <label for="new-password" class="block font-semibold text-neutral-700 mb-1">
            New Password (at least {{ MIN_PASSWORD_LENGTH }} characters)
          </label>
          <input
            id="new-password"
            v-model="newPassword"
            type="password"
            autocomplete="new-password"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900"
          />
        </div>
        <div>
          <label for="confirm-password" class="block font-semibold text-neutral-700 mb-1">
            Confirm New Password
          </label>
          <input
            id="confirm-password"
            v-model="confirmPassword"
            type="password"
            autocomplete="new-password"
            required
            class="w-full px-3 py-2 border border-neutral-200 rounded-lg focus:outline-none focus:border-neutral-900"
          />
        </div>
        <p v-if="passwordError" role="alert" class="text-rose-600 font-medium">
          {{ passwordError }}
        </p>
      </form>

      <template #footer>
        <button
          type="button"
          class="px-4 py-2 bg-white border border-neutral-200 text-xs font-semibold text-neutral-700 hover:bg-neutral-50 rounded-lg cursor-pointer press"
          @click="showPasswordModal = false"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="change-password-form"
          class="px-4 py-2 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50"
          :disabled="savingPassword"
        >
          {{ savingPassword ? 'Saving...' : 'Change Password' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
