<script setup lang="ts">
import { RouterLink } from 'vue-router'
import { HelpTopicItem, JOINING_TOPICS } from '@/features/help'
</script>

<template>
  <section aria-labelledby="driver-questions" class="border-t border-neutral-200 bg-white">
    <div
      class="mx-auto grid max-w-6xl gap-x-12 gap-y-7 px-5 py-16 sm:px-6 sm:py-20 lg:grid-cols-12"
    >
      <div class="lg:col-span-4">
        <h2
          id="driver-questions"
          class="text-2xl font-bold tracking-[-0.03em] text-balance text-neutral-950 sm:text-3xl"
        >
          Questions from drivers
        </h2>
        <RouterLink
          :to="{ path: '/help', hash: '#drivers' }"
          class="mt-2 inline-flex min-h-11 items-center text-base font-semibold text-neutral-950 underline underline-offset-4 hover:text-neutral-600"
        >
          See all driver answers
        </RouterLink>
      </div>
      <div class="divide-y divide-neutral-200 border-y border-neutral-200 lg:col-span-8">
        <HelpTopicItem v-for="topic in JOINING_TOPICS" :key="topic.question" :topic="topic" />
      </div>
    </div>
  </section>
</template>
