<script setup lang="ts">
import type { HelpTopic } from '@/features/help/data/helpTopics'

defineProps<{
  id: string
  heading: string
  topics: HelpTopic[]
}>()
</script>

<template>
  <section :id="id" :aria-labelledby="`${id}-heading`" class="scroll-mt-20">
    <h2 :id="`${id}-heading`" class="text-2xl font-bold tracking-[-0.03em] text-neutral-950">
      {{ heading }}
    </h2>
    <div class="mt-6 space-y-7">
      <div v-for="topic in topics" :key="topic.question">
        <h3 class="text-base font-bold text-neutral-950">{{ topic.question }}</h3>
        <p class="mt-1.5 text-base leading-relaxed text-pretty text-neutral-600">
          {{ topic.answer }}
        </p>
      </div>
    </div>
  </section>
</template>
