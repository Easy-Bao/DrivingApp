<script setup lang="ts">
import { computed } from 'vue'
import { Icon } from '@iconify/vue'
import AppIllustration from '@web/ui/atoms/AppIllustration.vue'
import type { IllustrationName } from '@web/ui/atoms/AppIllustration.vue'

const props = withDefaults(
  defineProps<{
    colspan: number
    title?: string
    description?: string
    illustration?: IllustrationName | null
    loading?: boolean
    showReset?: boolean
    resetLabel?: string
  }>(),
  {
    title: 'No matching records',
    description: undefined,
    illustration: 'search',
    loading: false,
    showReset: false,
    resetLabel: 'Reset filters',
  },
)

const emit = defineEmits<{
  (e: 'reset'): void
}>()

const resolvedDescription = computed(() => {
  if (props.description !== undefined) return props.description
  return props.loading ? '' : 'Try adjusting your search query or filters.'
})
</script>

<template>
  <tr>
    <td :colspan="colspan" class="px-4 py-12 text-center">
      <div
        class="mx-auto max-w-sm flex flex-col items-center gap-2"
        :role="loading ? 'status' : undefined"
        :aria-live="loading ? 'polite' : undefined"
      >
        <span v-if="loading" class="h-24 flex items-center justify-center">
          <Icon
            icon="lucide:loader-2"
            class="text-xl text-neutral-500 animate-spin"
            aria-hidden="true"
          />
        </span>
        <AppIllustration v-else-if="illustration" :name="illustration" class="h-20 mb-1" />
        <p class="text-[13px] font-semibold text-neutral-800">{{ title }}</p>
        <p v-if="resolvedDescription" class="text-[11px] text-neutral-500">
          {{ resolvedDescription }}
        </p>
        <button
          v-if="showReset && !loading"
          type="button"
          class="mt-1 h-8 px-3 rounded-lg text-xs font-medium bg-white border border-neutral-200 shadow-xs text-neutral-700 hover:bg-neutral-50 hover:text-neutral-900 press cursor-pointer"
          @click="emit('reset')"
        >
          {{ resetLabel }}
        </button>
      </div>
    </td>
  </tr>
</template>
