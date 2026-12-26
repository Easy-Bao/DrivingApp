<script setup lang="ts">
import { computed } from 'vue'

const props = withDefaults(
  defineProps<{
    colspan: number
    title?: string
    description?: string
    loading?: boolean
    showReset?: boolean
    resetLabel?: string
  }>(),
  {
    title: 'No matching records',
    description: undefined,
    loading: false,
    showReset: false,
    resetLabel: 'Reset filters',
  },
)

const emit = defineEmits<{
  (e: 'reset'): void
}>()

const resolvedDescription = computed(() => {
  if (props.loading) return ''
  if (props.description !== undefined) return props.description
  return ''
})

const skeletonColumns = computed(() => Math.max(1, Math.min(props.colspan, 8)))
</script>

<template>
  <template v-if="loading">
    <tr role="status" aria-live="polite">
      <td :colspan="colspan" class="px-4 py-3">
        <span class="sr-only">{{ title }}</span>
        <div class="space-y-3" aria-hidden="true">
          <div
            v-for="row in 4"
            :key="row"
            class="grid gap-4 py-1.5"
            :style="{ gridTemplateColumns: `repeat(${skeletonColumns}, minmax(0, 1fr))` }"
          >
            <span
              v-for="column in skeletonColumns"
              :key="column"
              class="h-3.5 rounded bg-neutral-100"
              :class="
                column === 1 ? 'w-4/5' : column === skeletonColumns ? 'ms-auto w-2/3' : 'w-3/4'
              "
            />
          </div>
        </div>
      </td>
    </tr>
  </template>
  <tr v-else>
    <td :colspan="colspan" class="px-4 py-10 text-center">
      <div class="mx-auto flex flex-col items-center gap-1.5">
        <p class="text-[13px] font-medium text-neutral-800">{{ title }}</p>
        <p v-if="resolvedDescription" class="text-xs text-neutral-500">
          {{ resolvedDescription }}
        </p>
        <button
          v-if="showReset"
          type="button"
          class="mt-1.5 h-8 px-3 rounded-lg text-xs font-medium bg-white border border-neutral-200 text-neutral-700 hover:bg-neutral-50 hover:text-neutral-900 press cursor-pointer"
          @click="emit('reset')"
        >
          {{ resetLabel }}
        </button>
      </div>
    </td>
  </tr>
</template>
