<script setup lang="ts">
import { computed, reactive, ref, watch } from 'vue'
import { useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import { signOut, useAuthSession } from '@/core'
import {
  LoadErrorBanner,
  ModalDialog,
  PageHeader,
  ToastBanner,
  formatTimestamp,
  getInitials,
  useToast,
} from '@/shared'
import {
  MAX_NAME_LENGTH,
  MAX_PASSWORD_BYTES,
  MIN_PASSWORD_LENGTH,
  normalizeAccountName,
  useAccount,
} from '@/features/account'
import { ROUTE_NAMES } from '@/shared/routing'

const router = useRouter()
const authSession = useAuthSession()
const { account, loading, error, refresh, rename, changePassword } = useAccount()
const { message: toastMessage, tone: toastTone, showToast, dismissToast } = useToast('success')

const fullName = ref(authSession.value.operatorName)
const nameTouched = ref(false)
const savingName = ref(false)
const nameInput = ref<HTMLInputElement | null>(null)

watch(
  () => account.value?.name,
  (name) => {
    if (name !== undefined) {
      fullName.value = name
      nameTouched.value = false
    }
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
const nameError = computed(() => {
  if (!nameTouched.value) return ''
  const normalized = normalizeAccountName(fullName.value)
  if (!normalized) return 'Enter your name.'
  if ([...normalized].length > MAX_NAME_LENGTH) {
    return `Use ${MAX_NAME_LENGTH} characters or fewer.`
  }
  return ''
})

const showPasswordModal = ref(false)
const currentPassword = ref('')
const newPassword = ref('')
const confirmPassword = ref('')
const passwordTouched = reactive({ current: false, next: false, confirm: false })
const showPasswords = ref(false)
const passwordError = ref('')
const savingPassword = ref(false)
const currentPasswordInput = ref<HTMLInputElement | null>(null)
const newPasswordInput = ref<HTMLInputElement | null>(null)
const confirmPasswordInput = ref<HTMLInputElement | null>(null)

const currentPasswordError = computed(() => {
  if (!passwordTouched.current) return ''
  return currentPassword.value ? '' : 'Enter your current password.'
})

const newPasswordError = computed(() => {
  if (!passwordTouched.next) return ''
  if (!newPassword.value) return 'Enter a new password.'
  if (newPassword.value.length < MIN_PASSWORD_LENGTH) {
    return `Use a password of at least ${MIN_PASSWORD_LENGTH} characters.`
  }
  if (new TextEncoder().encode(newPassword.value).length > MAX_PASSWORD_BYTES) {
    return 'Use a shorter password.'
  }
  if (currentPassword.value && newPassword.value === currentPassword.value) {
    return 'Choose a password different from your current one.'
  }
  return ''
})

const confirmPasswordError = computed(() => {
  if (!passwordTouched.confirm) return ''
  if (!confirmPassword.value) return 'Confirm your new password.'
  if (newPassword.value !== confirmPassword.value) return 'The new passwords do not match.'
  return ''
})

function lockConsoleSession() {
  void signOut()
  void router.push({ name: ROUTE_NAMES.login, query: { redirect: '/account/profile' } })
}

async function saveName() {
  if (savingName.value) return
  nameTouched.value = true
  if (nameError.value) {
    nameInput.value?.focus()
    return
  }
  if (!nameChanged.value) return
  savingName.value = true
  try {
    const result = await rename(fullName.value)
    if (!result.ok) {
      showToast(result.error, 'error')
      return
    }
    nameTouched.value = false
    showToast('Name saved.')
  } finally {
    savingName.value = false
  }
}

function openPasswordModal() {
  currentPassword.value = ''
  newPassword.value = ''
  confirmPassword.value = ''
  passwordTouched.current = false
  passwordTouched.next = false
  passwordTouched.confirm = false
  showPasswords.value = false
  passwordError.value = ''
  showPasswordModal.value = true
}

function closePasswordModal() {
  if (savingPassword.value) return
  showPasswordModal.value = false
}

async function submitPasswordChange() {
  if (savingPassword.value) return
  passwordTouched.current = true
  passwordTouched.next = true
  passwordTouched.confirm = true
  passwordError.value = ''

  if (currentPasswordError.value) {
    currentPasswordInput.value?.focus()
    return
  }
  if (newPasswordError.value) {
    newPasswordInput.value?.focus()
    return
  }
  if (confirmPasswordError.value) {
    confirmPasswordInput.value?.focus()
    return
  }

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
  <div class="space-y-5">
    <PageHeader title="Profile">
      <template #actions>
        <button
          type="button"
          class="h-8 px-3 bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 hover:text-neutral-900 rounded-lg cursor-pointer press"
          @click="openPasswordModal"
        >
          Change Password
        </button>
        <button
          type="button"
          class="h-8 px-3 bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 hover:text-neutral-900 rounded-lg cursor-pointer press"
          @click="lockConsoleSession"
        >
          Lock Session
        </button>
      </template>
    </PageHeader>

    <ToastBanner :message="toastMessage" :tone="toastTone" @dismiss="dismissToast" />
    <LoadErrorBanner :message="error" :retrying="loading" @retry="refresh()" />

    <form
      novalidate
      :aria-busy="loading && !account"
      class="surface-card p-6 space-y-6"
      @submit.prevent="saveName"
    >
      <div class="flex flex-col sm:flex-row sm:items-center gap-4 border-b border-neutral-100 pb-5">
        <div
          class="size-12 bg-neutral-900 text-white flex items-center justify-center font-semibold text-base shrink-0 rounded-xl"
        >
          {{ initials }}
        </div>
        <div class="space-y-0.5">
          <h2 class="text-base font-semibold text-neutral-950">{{ displayName }}</h2>
          <p class="text-xs text-neutral-500">Admin</p>
        </div>
      </div>

      <div class="space-y-5 text-xs">
        <div class="max-w-lg">
          <label for="profile-full-name" class="block font-medium text-neutral-700 mb-1.5">
            Full Name
          </label>
          <input
            id="profile-full-name"
            ref="nameInput"
            v-model="fullName"
            type="text"
            :disabled="savingName"
            maxlength="100"
            autocomplete="name"
            :aria-invalid="Boolean(nameError) || undefined"
            :aria-describedby="nameError ? 'profile-full-name-error' : undefined"
            class="w-full h-9 px-3 bg-white border rounded-lg text-xs text-neutral-900 focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed transition-colors"
            :class="
              nameError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @blur="nameTouched = true"
          />
          <p
            v-if="nameError"
            id="profile-full-name-error"
            role="alert"
            class="mt-1 text-[11px] font-medium text-rose-700"
          >
            {{ nameError }}
          </p>
        </div>

        <dl class="detail-grid pt-2 border-t border-neutral-100">
          <div>
            <dt class="text-neutral-500">Email</dt>
            <dd class="mt-0.5 font-medium text-neutral-900 wrap-anywhere">{{ email }}</dd>
          </div>
          <div>
            <dt class="text-neutral-500">Phone</dt>
            <dd class="mt-0.5 font-medium text-neutral-900 tabular-nums">
              {{ account?.phone || '—' }}
            </dd>
          </div>
          <div>
            <dt class="text-neutral-500">Member Since</dt>
            <dd class="mt-0.5 font-medium text-neutral-900">
              {{ account?.joined_at ? formatTimestamp(account.joined_at) : '—' }}
            </dd>
          </div>
        </dl>
      </div>

      <div class="pt-4 border-t border-neutral-100 flex justify-end">
        <button
          type="submit"
          class="h-8 px-4 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
          :disabled="!nameChanged || Boolean(nameError) || savingName"
        >
          {{ savingName ? 'Saving…' : 'Save Name' }}
        </button>
      </div>
    </form>

    <ModalDialog
      :open="showPasswordModal"
      :dismissible="!savingPassword"
      title="Change Password"
      size="md"
      close-label="Close"
      @update:open="(open) => !open && closePasswordModal()"
    >
      <form
        id="change-password-form"
        novalidate
        class="space-y-3 text-xs"
        @submit.prevent="submitPasswordChange"
      >
        <div class="flex items-center justify-end">
          <button
            type="button"
            :disabled="savingPassword"
            :aria-pressed="showPasswords"
            class="inline-flex items-center gap-1.5 text-[11px] font-medium text-neutral-600 hover:text-neutral-900 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer"
            @click="showPasswords = !showPasswords"
          >
            <Icon
              :icon="showPasswords ? 'lucide:eye-off' : 'lucide:eye'"
              class="text-xs"
              aria-hidden="true"
            />
            <span>{{ showPasswords ? 'Hide passwords' : 'Show passwords' }}</span>
          </button>
        </div>
        <div>
          <label for="current-password" class="block font-medium text-neutral-700 mb-1">
            Current Password
          </label>
          <input
            id="current-password"
            ref="currentPasswordInput"
            v-model="currentPassword"
            :type="showPasswords ? 'text' : 'password'"
            :disabled="savingPassword"
            :aria-invalid="Boolean(currentPasswordError || passwordError) || undefined"
            :aria-describedby="
              currentPasswordError
                ? 'current-password-error'
                : passwordError
                  ? 'profile-password-error'
                  : undefined
            "
            autocomplete="current-password"
            required
            class="w-full h-9 px-3 border rounded-lg focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:cursor-not-allowed transition-colors"
            :class="
              currentPasswordError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @input="passwordError = ''"
            @blur="passwordTouched.current = true"
          />
          <p
            v-if="currentPasswordError"
            id="current-password-error"
            role="alert"
            class="mt-1 text-[11px] font-medium text-rose-700"
          >
            {{ currentPasswordError }}
          </p>
        </div>
        <div>
          <label for="new-password" class="block font-medium text-neutral-700 mb-1">
            New Password (at least {{ MIN_PASSWORD_LENGTH }} characters)
          </label>
          <input
            id="new-password"
            ref="newPasswordInput"
            v-model="newPassword"
            :type="showPasswords ? 'text' : 'password'"
            :disabled="savingPassword"
            :aria-invalid="Boolean(newPasswordError) || undefined"
            :aria-describedby="newPasswordError ? 'new-password-error' : undefined"
            autocomplete="new-password"
            required
            class="w-full h-9 px-3 border rounded-lg focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:cursor-not-allowed transition-colors"
            :class="
              newPasswordError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @input="passwordError = ''"
            @blur="passwordTouched.next = true"
          />
          <p
            v-if="newPasswordError"
            id="new-password-error"
            role="alert"
            class="mt-1 text-[11px] font-medium text-rose-700"
          >
            {{ newPasswordError }}
          </p>
        </div>
        <div>
          <label for="confirm-password" class="block font-medium text-neutral-700 mb-1">
            Confirm New Password
          </label>
          <input
            id="confirm-password"
            ref="confirmPasswordInput"
            v-model="confirmPassword"
            :type="showPasswords ? 'text' : 'password'"
            :disabled="savingPassword"
            :aria-invalid="Boolean(confirmPasswordError) || undefined"
            :aria-describedby="confirmPasswordError ? 'confirm-password-error' : undefined"
            autocomplete="new-password"
            required
            class="w-full h-9 px-3 border rounded-lg focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:cursor-not-allowed transition-colors"
            :class="
              confirmPasswordError
                ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                : 'border-neutral-300 focus:border-neutral-900 focus:ring-neutral-900'
            "
            @input="passwordError = ''"
            @blur="passwordTouched.confirm = true"
          />
          <p
            v-if="confirmPasswordError"
            id="confirm-password-error"
            role="alert"
            class="mt-1 text-[11px] font-medium text-rose-700"
          >
            {{ confirmPasswordError }}
          </p>
        </div>
        <p
          v-if="passwordError"
          id="profile-password-error"
          role="alert"
          class="text-rose-700 font-medium"
        >
          {{ passwordError }}
        </p>
      </form>

      <template #footer>
        <button
          type="button"
          :disabled="savingPassword"
          class="h-8 px-3 bg-white border border-neutral-200 text-xs font-medium text-neutral-700 hover:bg-neutral-50 rounded-lg disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
          @click="closePasswordModal"
        >
          Cancel
        </button>
        <button
          type="submit"
          form="change-password-form"
          class="h-8 px-4 bg-neutral-900 text-white text-xs font-semibold hover:bg-neutral-800 rounded-lg cursor-pointer press disabled:opacity-50 disabled:cursor-not-allowed"
          :disabled="savingPassword"
        >
          {{ savingPassword ? 'Saving…' : 'Change Password' }}
        </button>
      </template>
    </ModalDialog>
  </div>
</template>
