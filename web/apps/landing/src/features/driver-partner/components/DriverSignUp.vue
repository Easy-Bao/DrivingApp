<script setup lang="ts">
import DriverAppLink from '@/features/driver-partner/components/DriverAppLink.vue'
</script>

<template>
  <section aria-labelledby="driver-sign-up" class="bg-white pb-16 sm:pb-20">
    <div class="mx-auto max-w-6xl px-5 sm:px-6">
      <div
        class="flex flex-col gap-6 rounded-3xl bg-neutral-950 px-6 py-9 sm:flex-row sm:items-center sm:justify-between sm:px-10 sm:py-12"
      >
        <div>
          <h2
            id="driver-sign-up"
            class="text-2xl font-bold tracking-[-0.03em] text-balance text-white sm:text-3xl"
          >
            Ready to drive?
          </h2>
          <p class="mt-2.5 text-base text-pretty text-neutral-300">
            Sign up in the driver app and start with 100 free credits.
          </p>
        </div>
        <DriverAppLink on-dark />
      </div>
    </div>
  </section>
</template>
