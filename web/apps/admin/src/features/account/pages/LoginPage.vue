<script setup lang="ts">
import { computed, ref } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import { Icon } from '@iconify/vue'
import { sanitizeRedirectPath, signInWithPassword } from '@/core'

const EMAIL_PATTERN = /^[^\s@]+@[^\s@]+\.[^\s@]{2,}$/

const route = useRoute()
const router = useRouter()

const email = ref('')
const password = ref('')
const showPassword = ref(false)
const emailTouched = ref(false)
const passwordTouched = ref(false)
const errorMessage = ref('')
const submitting = ref(false)

const emailInput = ref<HTMLInputElement | null>(null)
const passwordInput = ref<HTMLInputElement | null>(null)

const redirectTarget = computed(() => sanitizeRedirectPath(route.query.redirect))

function validateEmail(value: string): string {
  const trimmed = value.trim()
  if (!trimmed) return 'Enter your email address.'
  if (!EMAIL_PATTERN.test(trimmed)) return 'Enter a valid email address.'
  return ''
}

function validatePassword(value: string): string {
  if (!value) return 'Enter your password.'
  return ''
}

const emailError = computed(() => (emailTouched.value ? validateEmail(email.value) : ''))
const passwordError = computed(() =>
  passwordTouched.value ? validatePassword(password.value) : '',
)

const emailDescribedBy = computed(() => {
  if (emailError.value) return 'operator-email-error'
  if (errorMessage.value) return 'login-error'
  return undefined
})

const passwordDescribedBy = computed(() => {
  if (passwordError.value) return 'operator-password-error'
  if (errorMessage.value) return 'login-error'
  return undefined
})

function onEmailInput() {
  errorMessage.value = ''
}

function onEmailBlur() {
  emailTouched.value = true
}

function onPasswordInput() {
  errorMessage.value = ''
}

function onPasswordBlur() {
  passwordTouched.value = true
}

async function submitSignIn() {
  if (submitting.value) return
  emailTouched.value = true
  passwordTouched.value = true
  errorMessage.value = ''

  if (emailError.value) {
    emailInput.value?.focus()
    return
  }
  if (passwordError.value) {
    passwordInput.value?.focus()
    return
  }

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
  <div class="min-h-screen min-h-dvh bg-white grid lg:grid-cols-[minmax(0,1fr)_minmax(0,1.05fr)]">
    <div class="flex flex-col px-6 py-7 sm:px-12 sm:py-10">
      <header>
        <span class="text-[17px] font-bold tracking-[-0.03em] text-neutral-950 select-none">
          RideCo
        </span>
      </header>

      <main class="w-full max-w-[22rem] mx-auto my-auto py-12">
        <h1 class="text-[28px] leading-tight font-bold tracking-[-0.03em] text-neutral-950">
          Sign in
        </h1>

        <form novalidate class="mt-7 space-y-5" @submit.prevent="submitSignIn">
          <div class="space-y-1.5">
            <label for="operator-email" class="block text-[13px] font-medium text-neutral-800">
              Email
            </label>
            <input
              id="operator-email"
              ref="emailInput"
              v-model="email"
              type="email"
              required
              autocomplete="username"
              placeholder="name@rideco.ph"
              :disabled="submitting"
              :aria-invalid="Boolean(emailError || errorMessage) || undefined"
              :aria-describedby="emailDescribedBy"
              class="w-full h-11 px-3.5 rounded-lg bg-white border text-sm text-neutral-950 placeholder:text-neutral-400 focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed transition-colors"
              :class="
                emailError
                  ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                  : 'border-neutral-300 hover:border-neutral-400 focus:border-neutral-950 focus:ring-neutral-950'
              "
              @input="onEmailInput"
              @blur="onEmailBlur"
            />
            <p
              v-if="emailError"
              id="operator-email-error"
              role="alert"
              class="text-xs font-medium text-rose-700"
            >
              {{ emailError }}
            </p>
          </div>

          <div class="space-y-1.5">
            <label for="operator-password" class="block text-[13px] font-medium text-neutral-800">
              Password
            </label>
            <div class="relative">
              <input
                id="operator-password"
                ref="passwordInput"
                v-model="password"
                :type="showPassword ? 'text' : 'password'"
                required
                autocomplete="current-password"
                placeholder="Enter your password"
                :disabled="submitting"
                :aria-invalid="Boolean(passwordError || errorMessage) || undefined"
                :aria-describedby="passwordDescribedBy"
                class="w-full h-11 ps-3.5 pe-11 rounded-lg bg-white border text-sm text-neutral-950 placeholder:text-neutral-400 focus:outline-none focus:ring-1 disabled:bg-neutral-50 disabled:text-neutral-500 disabled:cursor-not-allowed transition-colors"
                :class="
                  passwordError
                    ? 'border-rose-500 focus:border-rose-600 focus:ring-rose-600'
                    : 'border-neutral-300 hover:border-neutral-400 focus:border-neutral-950 focus:ring-neutral-950'
                "
                @input="onPasswordInput"
                @blur="onPasswordBlur"
              />
              <button
                type="button"
                :disabled="submitting"
                :aria-pressed="showPassword"
                :aria-label="showPassword ? 'Hide password' : 'Show password'"
                class="absolute end-1.5 top-1/2 -translate-y-1/2 size-8 flex items-center justify-center rounded-md text-neutral-500 hover:text-neutral-950 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed transition-colors cursor-pointer"
                @click="showPassword = !showPassword"
              >
                <Icon
                  :icon="showPassword ? 'lucide:eye-off' : 'lucide:eye'"
                  class="text-base"
                  aria-hidden="true"
                />
              </button>
            </div>
            <p
              v-if="passwordError"
              id="operator-password-error"
              role="alert"
              class="text-xs font-medium text-rose-700"
            >
              {{ passwordError }}
            </p>
          </div>

          <div class="space-y-3 pt-1">
            <button
              type="submit"
              :disabled="submitting"
              class="w-full h-11 px-4 rounded-lg bg-neutral-950 hover:bg-neutral-800 disabled:opacity-60 disabled:cursor-wait text-white text-sm font-bold cursor-pointer press"
            >
              {{ submitting ? 'Signing in…' : 'Sign in' }}
            </button>

            <div class="min-h-5">
              <p
                v-if="errorMessage"
                id="login-error"
                role="alert"
                class="text-[13px] font-medium text-rose-700"
              >
                {{ errorMessage }}
              </p>
            </div>
          </div>
        </form>
      </main>
    </div>

    <aside
      aria-hidden="true"
      class="hidden lg:flex items-center justify-center bg-[#090d16] p-12 overflow-hidden"
    >
      <svg viewBox="0 0 480 380" class="w-full max-w-lg h-auto" fill="none">
        <g stroke="#1e293b" stroke-width="1">
          <line x1="0" y1="60" x2="480" y2="60" />
          <line x1="0" y1="120" x2="480" y2="120" />
          <line x1="0" y1="180" x2="480" y2="180" />
          <line x1="0" y1="240" x2="480" y2="240" />
          <line x1="0" y1="300" x2="480" y2="300" />
          <line x1="80" y1="0" x2="80" y2="380" />
          <line x1="160" y1="0" x2="160" y2="380" />
          <line x1="240" y1="0" x2="240" y2="380" />
          <line x1="320" y1="0" x2="320" y2="380" />
          <line x1="400" y1="0" x2="400" y2="380" />
        </g>

        <polyline
          points="80,300 80,240 240,240 240,120 400,120 400,60"
          stroke="#1f7a53"
          stroke-width="2.5"
        />

        <polyline points="160,300 160,180 320,180 320,120" stroke="#334155" stroke-width="1.5" />

        <rect x="75" y="295" width="10" height="10" fill="#ffffff" />
        <rect x="236" y="236" width="8" height="8" fill="#1f7a53" />
        <rect x="236" y="116" width="8" height="8" fill="#1f7a53" />
        <rect x="395" y="55" width="10" height="10" fill="#1f7a53" />

        <rect x="157" y="297" width="6" height="6" fill="#475569" />
        <rect x="157" y="177" width="6" height="6" fill="#475569" />
        <rect x="317" y="117" width="6" height="6" fill="#475569" />
      </svg>
    </aside>
  </div>
</template>
