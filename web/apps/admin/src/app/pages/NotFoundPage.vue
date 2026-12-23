<script setup lang="ts">
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import { useSafeBack } from '@/shared'

const goBack = useSafeBack('/dashboard/overview')
</script>

<template>
  <div class="min-h-[60dvh] w-full flex items-center justify-center p-4 sm:p-6">
    <div
      class="w-full max-w-md bg-white border border-neutral-200 p-6 sm:p-8 text-center space-y-5 rounded-xl shadow-card"
    >
      <AppIllustration name="mapRoute" class="h-28 mx-auto" />
      <div class="space-y-1.5">
        <p class="text-[11px] font-mono font-bold uppercase tracking-wider text-neutral-500">
          Error 404
        </p>
        <h1 class="text-xl font-bold text-neutral-900 tracking-tight">Page Not Found</h1>
        <p class="text-xs text-neutral-500 leading-relaxed">
          The requested page does not exist or has been moved.
        </p>
      </div>

      <div class="flex flex-col sm:flex-row items-center justify-center gap-2.5 pt-2">
        <button
          type="button"
          class="w-full sm:w-auto px-4 py-2 rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-semibold text-neutral-700 cursor-pointer press"
          @click="goBack"
        >
          Go Back
        </button>
        <RouterLink
          to="/dashboard/overview"
          class="w-full sm:w-auto px-4 py-2 rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold transition-colors press"
        >
          Return to Overview
        </RouterLink>
      </div>
    </div>
  </div>
</template>
