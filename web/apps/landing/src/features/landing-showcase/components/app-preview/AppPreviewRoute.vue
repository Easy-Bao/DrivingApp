<script setup lang="ts">
import AppPreviewPin from '@/features/landing-showcase/components/app-preview/AppPreviewPin.vue'
import { PREVIEW_TRIP } from '@/features/landing-showcase/data/appPreview'

defineProps<{
  pickupDetail?: string
  dropoffDetail?: string
}>()
</script>

<template>
  <div class="grid grid-cols-[1.25rem_1fr] items-center gap-x-4">
    <AppPreviewPin tone="pickup" class="w-5" />
    <div>
      <p class="flex justify-between text-[0.8125rem] leading-4 text-neutral-500">
        Pick up
        <span v-if="pickupDetail" class="text-neutral-950 tabular-nums">{{ pickupDetail }}</span>
      </p>
      <p class="mt-0.5 text-base leading-5 font-bold text-neutral-950">{{ PREVIEW_TRIP.pickup }}</p>
    </div>
    <span class="mx-auto h-3 border-l-2 border-dotted border-neutral-300" />
    <span />
    <AppPreviewPin tone="dropoff" class="w-5" />
    <div>
      <p class="flex justify-between text-[0.8125rem] leading-4 text-neutral-500">
        Drop off
        <span v-if="dropoffDetail" class="text-neutral-950 tabular-nums">{{ dropoffDetail }}</span>
      </p>
      <p class="mt-0.5 text-base leading-5 font-bold text-neutral-950">
        {{ PREVIEW_TRIP.dropoff }}
      </p>
    </div>
  </div>
</template>
