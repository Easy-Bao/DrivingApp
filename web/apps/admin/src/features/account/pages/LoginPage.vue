<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import { sanitizeRedirectPath, signInWithPassword } from '@/core'

const route = useRoute()
const router = useRouter()

const email = ref('')
const password = ref('')
const showPassword = ref(false)
const errorMessage = ref('')
const submitting = ref(false)

const redirectTarget = computed(() => sanitizeRedirectPath(route.query.redirect))

function clearError() {
  errorMessage.value = ''
}

async function submitSignIn() {
  if (submitting.value) return
  errorMessage.value = ''
  submitting.value = true
  try {
    const result = await signInWithPassword(email.value, password.value)
    if (!result.ok) {
      errorMessage.value = result.error
      return
    }
    password.value = ''
    await router.replace(redirectTarget.value)
  } finally {
    submitting.value = false
  }
}
</script>

<template>
  <div class="min-h-screen min-h-dvh bg-neutral-100 flex items-center justify-center p-4 sm:p-6">
    <div class="w-full max-w-md bg-white border border-neutral-200 shadow-card rounded-xl">
      <div class="px-5 sm:px-6 py-4 sm:py-5 border-b border-neutral-100">
        <h1 class="text-base font-bold text-neutral-900 tracking-tight">EasyRide Admin</h1>
      </div>

      <form class="p-5 sm:p-6 space-y-4 text-xs" @submit.prevent="submitSignIn">
        <div
          v-if="route.query.redirect"
          class="p-3 bg-neutral-50 border border-neutral-200 text-neutral-800 text-xs rounded-lg"
        >
          Sign in to continue to
          <span class="font-mono font-semibold">{{ redirectTarget }}</span
          >.
        </div>

        <div class="space-y-1.5">
          <label for="operator-email" class="block font-semibold text-neutral-800">Email</label>
          <input
            id="operator-email"
            v-model="email"
            type="email"
            required
            autocomplete="username"
            placeholder="you@example.com"
            :disabled="submitting"
            :aria-invalid="Boolean(errorMessage) || undefined"
            :aria-describedby="errorMessage ? 'login-error' : undefined"
            class="w-full px-3 py-2 rounded-lg bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="clearError"
          />
        </div>

        <div class="space-y-1.5">
          <div class="flex items-center justify-between gap-2">
            <label for="operator-password" class="block font-semibold text-neutral-800">
              Password
            </label>
            <RouterLink
              to="/auth/forgot-password"
              class="text-neutral-600 hover:text-neutral-900 underline-offset-2 hover:underline"
            >
              Forgot password?
            </RouterLink>
          </div>
          <div class="relative">
            <input
              id="operator-password"
              v-model="password"
              :type="showPassword ? 'text' : 'password'"
              required
              autocomplete="current-password"
              placeholder="Your password"
              :disabled="submitting"
              :aria-invalid="Boolean(errorMessage) || undefined"
              :aria-describedby="errorMessage ? 'login-error' : undefined"
              class="w-full px-3 pr-9 py-2 rounded-lg bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
              @input="clearError"
            />
            <button
              type="button"
              :disabled="submitting"
              :aria-pressed="showPassword"
              :aria-label="showPassword ? 'Hide password' : 'Show password'"
              class="absolute right-2 top-1/2 -translate-y-1/2 p-1 rounded-md text-neutral-500 hover:text-neutral-900 disabled:opacity-40 disabled:cursor-not-allowed transition-colors cursor-pointer"
              @click="showPassword = !showPassword"
            >
              <Icon
                :icon="showPassword ? 'lucide:eye-off' : 'lucide:eye'"
                class="text-sm"
                aria-hidden="true"
              />
            </button>
          </div>
        </div>

        <div
          v-if="errorMessage"
          id="login-error"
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
          {{ submitting ? 'Signing in…' : 'Sign in' }}
        </button>
      </form>
    </div>
  </div>
</template>
