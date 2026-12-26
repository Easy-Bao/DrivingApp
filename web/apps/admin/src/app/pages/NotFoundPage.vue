<script setup lang="ts">
import { useSafeBack } from '@/shared'

const goBack = useSafeBack('/dashboard/overview')
</script>

<template>
  <div class="min-h-[60dvh] w-full flex items-center justify-center p-4 sm:p-6">
    <div
      class="w-full max-w-md bg-white border border-neutral-200 p-6 sm:p-8 text-center space-y-5 rounded-xl"
    >
      <div class="space-y-1.5">
        <h1 class="text-xl font-semibold text-neutral-950 tracking-tight">Page Not Found</h1>
        <p class="text-xs text-neutral-500 leading-relaxed">
          The page you requested does not exist or has been moved.
        </p>
      </div>

      <div class="flex flex-col sm:flex-row items-center justify-center gap-2.5 pt-1">
        <button
          type="button"
          class="w-full sm:w-auto h-9 px-4 inline-flex items-center justify-center rounded-lg bg-white border border-neutral-200 hover:bg-neutral-50 text-xs font-semibold text-neutral-700 cursor-pointer press"
          @click="goBack"
        >
          Go Back
        </button>
        <RouterLink
          to="/dashboard/overview"
          class="w-full sm:w-auto h-9 px-4 inline-flex items-center justify-center rounded-lg bg-neutral-900 hover:bg-neutral-800 text-white text-xs font-semibold transition-colors press"
        >
          Return to Overview
        </RouterLink>
      </div>
    </div>
  </div>
</template>
