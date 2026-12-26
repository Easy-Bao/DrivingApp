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
  <div class="min-h-screen min-h-dvh bg-neutral-50 flex items-center justify-center p-4 sm:p-6">
    <div class="w-full max-w-sm bg-white border border-neutral-200 rounded-xl p-6 space-y-5">
      <div class="flex items-center gap-2.5">
        <span
          class="size-8 rounded-lg bg-neutral-900 text-white flex items-center justify-center shrink-0"
        >
          <svg
            viewBox="0 0 24 24"
            class="w-[18px] h-[18px]"
            fill="none"
            stroke="currentColor"
            stroke-width="2"
            stroke-linecap="round"
            stroke-linejoin="round"
            aria-hidden="true"
          >
            <polygon points="12,2 21,7 21,17 12,22 3,17 3,7" />
            <circle cx="12" cy="12" r="2.5" />
            <line x1="12" y1="2" x2="12" y2="9.5" />
            <line x1="20" y1="16.5" x2="14.2" y2="13.2" />
            <line x1="4" y1="16.5" x2="9.8" y2="13.2" />
          </svg>
        </span>
        <h1 class="text-lg font-semibold text-neutral-950 tracking-tight">RideCo Admin</h1>
      </div>

      <form class="space-y-4 text-xs" @submit.prevent="submitSignIn">
        <div
          v-if="route.query.redirect"
          class="px-3 py-2 bg-neutral-50 text-neutral-700 text-xs rounded-lg"
        >
          Sign in to continue to
          <span class="font-mono font-medium text-neutral-900">{{ redirectTarget }}</span
          >.
        </div>

        <div class="space-y-1.5">
          <label for="operator-email" class="block font-medium text-neutral-800">Email</label>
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
            class="w-full h-9 px-3 rounded-lg bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
            @input="clearError"
          />
        </div>

        <div class="space-y-1.5">
          <label for="operator-password" class="block font-medium text-neutral-800">
            Password
          </label>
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
              class="w-full h-9 ps-3 pe-9 rounded-lg bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900 disabled:bg-neutral-50 disabled:cursor-not-allowed"
              @input="clearError"
            />
            <button
              type="button"
              :disabled="submitting"
              :aria-pressed="showPassword"
              :aria-label="showPassword ? 'Hide password' : 'Show password'"
              class="absolute end-1.5 top-1/2 -translate-y-1/2 p-1.5 rounded-md text-neutral-500 hover:text-neutral-900 disabled:opacity-40 disabled:cursor-not-allowed transition-colors cursor-pointer"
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
          class="px-3 py-2 rounded-lg bg-rose-50 text-rose-800"
        >
          {{ errorMessage }}
        </div>

        <button
          type="submit"
          :disabled="submitting"
          class="w-full h-9 px-4 rounded-lg bg-neutral-900 hover:bg-neutral-800 disabled:opacity-60 disabled:cursor-wait text-white text-xs font-semibold cursor-pointer press"
        >
          {{ submitting ? 'Signing in…' : 'Sign in' }}
        </button>
      </form>
    </div>
  </div>
</template>
