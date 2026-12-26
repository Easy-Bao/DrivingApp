<script setup lang="ts">
import { env } from '@/shared/config/env'
</script>

<template>
  <section
    aria-labelledby="help-contact-heading"
    class="flex flex-col gap-6 rounded-3xl bg-neutral-950 px-6 py-8 sm:flex-row sm:items-center sm:justify-between sm:px-10 sm:py-10"
  >
    <div class="min-w-0">
      <h2
        id="help-contact-heading"
        class="text-2xl font-bold tracking-[-0.03em] text-balance text-white"
      >
        Still need help?
      </h2>
      <template v-if="env.supportEmail">
        <p class="mt-2 text-base text-pretty text-neutral-300">
          Tell us the trip date and time, and what happened.
        </p>
        <p class="mt-1 text-base break-words text-white">{{ env.supportEmail }}</p>
      </template>
      <p v-else class="mt-2 text-base text-neutral-300">Support contact is not available yet.</p>
    </div>
    <a
      v-if="env.supportEmail"
      :href="`mailto:${env.supportEmail}`"
      class="inline-flex min-h-12 w-fit shrink-0 items-center rounded-full bg-white px-6 text-sm font-semibold text-neutral-950 transition-colors hover:bg-neutral-200 focus-visible:outline-2 focus-visible:outline-offset-2 focus-visible:outline-white"
    >
      Email Support
    </a>
  </section>
</template>
