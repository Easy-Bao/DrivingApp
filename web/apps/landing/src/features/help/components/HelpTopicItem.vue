<script setup lang="ts">
import type { HelpTopic } from '@/features/help/data/helpTopics'

defineProps<{
  topic: HelpTopic
  startsOpen?: boolean
}>()
</script>

<template>
  <details :open="startsOpen" class="topic">
    <summary
      class="flex min-h-14 cursor-pointer list-none items-start gap-3 py-4 text-base font-semibold text-neutral-950 hover:text-neutral-600"
    >
      <svg
        viewBox="0 0 24 24"
        fill="none"
        stroke="currentColor"
        stroke-width="2"
        stroke-linecap="round"
        stroke-linejoin="round"
        class="chevron mt-0.5 size-5 shrink-0 text-neutral-500"
        aria-hidden="true"
      >
        <path d="m6 9 6 6 6-6" />
      </svg>
      <span class="text-pretty">{{ topic.question }}</span>
    </summary>
    <div class="max-w-2xl pb-6 pl-8 text-base leading-relaxed text-pretty text-neutral-600">
      <ol v-if="topic.steps" class="list-decimal space-y-2 pl-5 marker:text-neutral-500">
        <li v-for="step in topic.steps" :key="step" class="pl-1.5">{{ step }}</li>
      </ol>
      <p v-if="topic.answer" :class="{ 'mt-3': topic.steps }">{{ topic.answer }}</p>
    </div>
  </details>
</template>

<style scoped>
.topic summary::-webkit-details-marker {
  display: none;
}

.chevron {
  rotate: -90deg;
}

.topic[open] .chevron {
  rotate: 0deg;
}

.topic::details-content {
  interpolate-size: allow-keywords;
  overflow: clip;
  contain: layout;
}

.topic:not([open])::details-content {
  block-size: 0;
}

@media (prefers-reduced-motion: no-preference) {
  .chevron {
    transition: rotate 220ms cubic-bezier(0.22, 1, 0.36, 1);
  }

  .topic::details-content {
    transition:
      block-size 260ms cubic-bezier(0.22, 1, 0.36, 1),
      content-visibility 260ms allow-discrete;
  }
}
</style>
