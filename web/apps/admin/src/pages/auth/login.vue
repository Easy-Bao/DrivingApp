<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import { sanitizeRedirectPath, signInWithPassword } from '@/core'

definePage({
  meta: { public: true, hideChrome: true },
})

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
    <div class="w-full max-w-md bg-white border border-neutral-300 shadow-sm rounded-lg">
      <div class="px-5 sm:px-6 py-4 sm:py-5 border-b border-neutral-200">
        <h1 class="text-base font-bold text-neutral-900 tracking-tight">EasyRide Admin</h1>
      </div>

      <form class="p-5 sm:p-6 space-y-4 text-xs" @submit.prevent="submitSignIn">
        <div
          v-if="route.query.redirect"
          class="p-3 bg-neutral-50 border border-neutral-300 text-neutral-800 text-xs rounded-lg"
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
            autocomplete="username"
            placeholder="you@example.com"
            :disabled="submitting"
            class="w-full px-3 py-2 bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900"
            @input="clearError"
          />
        </div>

        <div class="space-y-1.5">
          <label for="operator-password" class="block font-semibold text-neutral-800">
            Password
          </label>
          <div class="relative">
            <input
              id="operator-password"
              v-model="password"
              :type="showPassword ? 'text' : 'password'"
              autocomplete="current-password"
              placeholder="Your password"
              :disabled="submitting"
              class="w-full px-3 pr-9 py-2 bg-white border border-neutral-300 text-xs text-neutral-900 focus:outline-none focus:border-neutral-900 focus:ring-1 focus:ring-neutral-900"
              @input="clearError"
            />
            <button
              type="button"
              :aria-label="showPassword ? 'Hide password' : 'Show password'"
              class="absolute right-2 top-1/2 -translate-y-1/2 p-1 text-neutral-500 hover:text-neutral-900 transition-colors cursor-pointer"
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
          role="alert"
          class="p-2.5 bg-neutral-50 border border-neutral-300 border-l-2 border-l-rose-600 text-neutral-900"
        >
          {{ errorMessage }}
        </div>

        <button
          type="submit"
          :disabled="submitting"
          class="w-full py-2.5 px-4 bg-neutral-900 hover:bg-neutral-800 disabled:opacity-60 disabled:cursor-wait text-white text-xs font-semibold cursor-pointer press"
        >
          {{ submitting ? 'Signing in…' : 'Sign in' }}
        </button>
      </form>
    </div>
  </div>
</template>
