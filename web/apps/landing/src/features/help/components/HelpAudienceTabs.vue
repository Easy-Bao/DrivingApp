<script setup lang="ts">
import { motion } from 'motion-v'
import { nextTick } from 'vue'
import { HELP_AUDIENCES, type HelpAudienceId } from '@/features/help/data/helpTopics'

const props = defineProps<{ selected: HelpAudienceId }>()
const emit = defineEmits<{ select: [id: HelpAudienceId] }>()

const UNDERLINE = { type: 'spring', stiffness: 420, damping: 38 } as const

async function selectNeighbour() {
  const next = HELP_AUDIENCES.find((audience) => audience.id !== props.selected)
  if (!next) return
  emit('select', next.id)
  await nextTick()
  document.getElementById(next.id)?.focus()
}
</script>

<template>
  <div role="tablist" aria-label="Who needs help" class="flex gap-8">
    <button
      v-for="audience in HELP_AUDIENCES"
      :id="audience.id"
      :key="audience.id"
      type="button"
      role="tab"
      aria-controls="help-answers"
      :aria-selected="selected === audience.id"
      :tabindex="selected === audience.id ? 0 : -1"
      class="relative h-14 text-base font-semibold transition-colors"
      :class="
        selected === audience.id ? 'text-neutral-950' : 'text-neutral-500 hover:text-neutral-950'
      "
      @click="emit('select', audience.id)"
      @keydown.left.prevent="selectNeighbour"
      @keydown.right.prevent="selectNeighbour"
    >
      {{ audience.label }}
      <motion.span
        v-if="selected === audience.id"
        layout-id="help-audience"
        :transition="UNDERLINE"
        class="absolute inset-x-0 -bottom-px h-0.5 bg-neutral-950"
        aria-hidden="true"
      />
    </button>
  </div>
</template>
