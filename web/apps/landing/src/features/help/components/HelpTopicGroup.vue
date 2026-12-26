<script setup lang="ts">
import HelpTopicItem from '@/features/help/components/HelpTopicItem.vue'
import type { HelpGroup } from '@/features/help/data/helpTopics'

defineProps<{
  id: string
  group: HelpGroup
  startsOpen?: boolean
}>()
</script>

<template>
  <section :aria-labelledby="id" class="grid gap-x-12 gap-y-3 lg:grid-cols-12">
    <h2
      :id="id"
      class="text-xl font-bold tracking-[-0.025em] text-neutral-950 lg:col-span-4 lg:pt-3.5"
    >
      {{ group.title }}
    </h2>
    <div class="divide-y divide-neutral-200 border-y border-neutral-200 lg:col-span-8">
      <HelpTopicItem
        v-for="topic in group.topics"
        :key="topic.question"
        :topic="topic"
        :starts-open="startsOpen"
      />
    </div>
  </section>
</template>
