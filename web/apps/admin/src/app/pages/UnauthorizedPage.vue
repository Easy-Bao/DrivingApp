<script setup lang="ts">
import { computed } from 'vue'
import { useRoute, useRouter } from 'vue-router'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import { signOut } from '@/core'
import { ROUTE_NAMES } from '@/shared/routing'

const route = useRoute()
const router = useRouter()

const requestedPath = computed(() =>
  typeof route.query.from === 'string' ? route.query.from : 'this page',
)

function signInAgain() {
  const redirectTarget =
    typeof route.query.from === 'string' ? route.query.from : '/dashboard/overview'
  void signOut()
  void router.push({ name: ROUTE_NAMES.login, query: { redirect: redirectTarget } })
}
</script>

<template>
  <div class="min-h-[60dvh] w-full flex items-center justify-center p-4 sm:p-6">
    <div
      class="w-full max-w-md bg-white border border-neutral-200 shadow-card p-6 sm:p-8 text-center space-y-5 rounded-xl"
    >
      <AppIllustration name="secureSignIn" class="h-28 mx-auto" />
      <div class="space-y-1.5">
        <p class="text-[11px] font-mono font-bold uppercase tracking-wider text-neutral-500">
          403 · Restricted
        </p>
        <h1 class="text-xl font-bold text-neutral-900 tracking-tight">Restricted Access</h1>
        <p class="text-xs text-neutral-600 leading-relaxed">
          This account does not have admin access to
          <span class="font-mono text-neutral-900">{{ requestedPath }}</span
          >.
        </p>
      </div>

      <div class="flex flex-col sm:flex-row items-center justify-center gap-2.5 pt-2">
        <RouterLink
          to="/dashboard/overview"
          class="w-full sm:w-auto px-4 py-2 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-semibold text-neutral-800 transition-colors press"
        >
          Overview
        </RouterLink>
        <button
          type="button"
          class="w-full sm:w-auto px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold cursor-pointer press"
          @click="signInAgain"
        >
          Use Another Account
        </button>
      </div>
    </div>
  </div>
</template>
