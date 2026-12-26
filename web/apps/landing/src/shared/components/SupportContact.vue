<script setup lang="ts">
import { env } from '@/shared/config/env'
</script>

<template>
  <section aria-labelledby="support-contact-heading">
    <h2 id="support-contact-heading" class="text-lg font-bold tracking-[-0.02em] text-neutral-950">
      Contact support
    </h2>
    <a
      v-if="env.supportEmail"
      :href="`mailto:${env.supportEmail}`"
      class="mt-1 inline-flex min-h-11 items-center text-base font-medium break-all text-neutral-950 underline underline-offset-4 hover:text-neutral-600"
    >
      {{ env.supportEmail }}
    </a>
    <p v-else class="mt-2 text-base text-neutral-600">Support contact is not available yet.</p>
  </section>
</template>
