<script setup lang="ts">
import { ref } from 'vue'
import { MIN_PASSWORD_LENGTH, resetPassword, sendPasswordResetCode } from '@/features/account'

type Step = 'email' | 'reset' | 'done'

const step = ref<Step>('email')
const email = ref('')
const code = ref('')
const newPassword = ref('')
const confirmPassword = ref('')
const errorMessage = ref('')
const notice = ref('')
const submitting = ref(false)

const inputClass =
  'w-full px-3 py-2 rounded-lg bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed'

function clearError() {
  errorMessage.value = ''
}

async function sendCode() {
  if (submitting.value) return
  errorMessage.value = ''
  notice.value = ''
  submitting.value = true
  try {
    const result = await sendPasswordResetCode(email.value)
    if (!result.ok) {
      errorMessage.value = result.error
      return
    }
    step.value = 'reset'
    notice.value = `If ${email.value.trim()} is an admin account, a 6-digit code is on its way. It expires in 10 minutes.`
  } finally {
    submitting.value = false
  }
}

async function submitReset() {
  if (submitting.value) return
  errorMessage.value = ''
  submitting.value = true
  try {
    const result = await resetPassword(
      email.value,
      code.value,
      newPassword.value,
      confirmPassword.value,
    )
    if (!result.ok) {
      errorMessage.value = result.error
      return
    }
    newPassword.value = ''
    confirmPassword.value = ''
    code.value = ''
    step.value = 'done'
  } finally {
    submitting.value = false
  }
}

function useDifferentEmail() {
  step.value = 'email'
  code.value = ''
  newPassword.value = ''
  confirmPassword.value = ''
  notice.value = ''
  errorMessage.value = ''
}
</script>

<template>
  <div class="min-h-screen min-h-dvh bg-neutral-100 flex items-center justify-center p-4 sm:p-6">
    <div class="w-full max-w-md bg-white border border-neutral-200 shadow-card rounded-xl">
      <div class="px-5 sm:px-6 py-4 sm:py-5 border-b border-neutral-100">
        <h1 class="text-base font-bold text-neutral-900 tracking-tight">Reset your password</h1>
      </div>

      <div v-if="step === 'done'" class="p-5 sm:p-6 space-y-4 text-xs">
        <div
          role="status"
          class="p-3 rounded-lg bg-emerald-50 border border-emerald-200 text-emerald-800"
        >
          Your password was changed. Other devices signed in to this account will have to sign in again.
        </div>
        <RouterLink
          to="/auth/login"
          class="block w-full py-2.5 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-center font-semibold press"
        >
          Sign in with your new password
        </RouterLink>
      </div>

      <form
        v-else-if="step === 'email'"
        class="p-5 sm:p-6 space-y-4 text-xs"
        @submit.prevent="sendCode"
      >
        <p class="text-neutral-600">
          Enter the email you sign in with. We'll email you a code to set a new password.
        </p>
        <div class="space-y-1.5">
          <label for="reset-email" class="block font-semibold text-neutral-800">Email</label>
          <input
            id="reset-email"
            v-model="email"
            type="email"
            required
            autocomplete="username"
            placeholder="you@example.com"
            :disabled="submitting"
            :aria-invalid="Boolean(errorMessage) || undefined"
            :aria-describedby="errorMessage ? 'reset-error' : undefined"
            :class="inputClass"
            @input="clearError"
          />
        </div>
        <div
          v-if="errorMessage"
          id="reset-error"
          role="alert"
          class="p-2.5 rounded-lg bg-rose-50 border border-rose-200 text-rose-800"
        >
          {{ errorMessage }}
        </div>
        <button
          type="submit"
          :disabled="submitting"
          class="w-full py-2.5 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-60 disabled:cursor-wait text-white text-xs font-semibold cursor-pointer press"
        >
          {{ submitting ? 'Sending…' : 'Send code' }}
        </button>
      </form>

      <form v-else class="p-5 sm:p-6 space-y-4 text-xs" @submit.prevent="submitReset">
        <div
          v-if="notice"
          role="status"
          class="p-3 bg-neutral-50 border border-neutral-200 text-neutral-800 rounded-lg"
        >
          {{ notice }}
        </div>
        <div class="space-y-1.5">
          <label for="reset-code" class="block font-semibold text-neutral-800">Code</label>
          <input
            id="reset-code"
            v-model="code"
            type="text"
            inputmode="numeric"
            autocomplete="one-time-code"
            maxlength="6"
            required
            placeholder="6-digit code"
            :disabled="submitting"
            :class="[inputClass, 'font-mono tracking-widest']"
            @input="clearError"
          />
        </div>
        <div class="space-y-1.5">
          <label for="reset-new-password" class="block font-semibold text-neutral-800">
            New password (at least {{ MIN_PASSWORD_LENGTH }} characters)
          </label>
          <input
            id="reset-new-password"
            v-model="newPassword"
            type="password"
            required
            autocomplete="new-password"
            :disabled="submitting"
            :class="inputClass"
            @input="clearError"
          />
        </div>
        <div class="space-y-1.5">
          <label for="reset-confirm-password" class="block font-semibold text-neutral-800">
            Confirm new password
          </label>
          <input
            id="reset-confirm-password"
            v-model="confirmPassword"
            type="password"
            required
            autocomplete="new-password"
            :disabled="submitting"
            :class="inputClass"
            @input="clearError"
          />
        </div>
        <div
          v-if="errorMessage"
          id="reset-error"
          role="alert"
          class="p-2.5 rounded-lg bg-rose-50 border border-rose-200 text-rose-800"
        >
          {{ errorMessage }}
        </div>
        <button
          type="submit"
          :disabled="submitting"
          class="w-full py-2.5 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-60 disabled:cursor-wait text-white text-xs font-semibold cursor-pointer press"
        >
          {{ submitting ? 'Changing password…' : 'Change password' }}
        </button>
        <div class="flex flex-wrap items-center justify-between gap-2 text-neutral-600">
          <button
            type="button"
            :disabled="submitting"
            class="hover:text-neutral-900 hover:underline underline-offset-2 cursor-pointer disabled:opacity-50"
            @click="sendCode"
          >
            Send a new code
          </button>
          <button
            type="button"
            :disabled="submitting"
            class="hover:text-neutral-900 hover:underline underline-offset-2 cursor-pointer disabled:opacity-50"
            @click="useDifferentEmail"
          >
            Use a different email
          </button>
        </div>
      </form>

      <div v-if="step !== 'done'" class="px-5 sm:px-6 pb-5 text-xs">
        <RouterLink
          to="/auth/login"
          class="text-neutral-600 hover:text-neutral-900 hover:underline underline-offset-2"
        >
          Back to sign in
        </RouterLink>
      </div>
    </div>
  </div>
</template>
