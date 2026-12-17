<script setup lang="ts">
import { computed, ref, watch } from 'vue'
import { Icon } from '@iconify/vue'

const props = withDefaults(
  defineProps<{
    url: string | null
    loading: boolean
    error: string | null
    contentType?: string
    title?: string
    alt: string
    loadingText?: string
  }>(),
  {
    contentType: 'image/png',
    title: 'Document',
    loadingText: 'Opening document…',
  },
)

const emit = defineEmits<{
  (e: 'retry'): void
}>()

const ZOOM_STEPS = [1, 1.5, 2] as const
const zoomIndex = ref(0)
const rotation = ref(0)
const imageError = ref(false)

const isPdf = computed(() => props.contentType === 'application/pdf')
const zoom = computed(() => ZOOM_STEPS[zoomIndex.value] ?? 1)
const hasTransform = computed(() => zoomIndex.value > 0 || rotation.value % 360 !== 0)

watch(
  () => props.url,
  () => {
    zoomIndex.value = 0
    rotation.value = 0
    imageError.value = false
  },
)

function zoomIn() {
  if (zoomIndex.value < ZOOM_STEPS.length - 1) zoomIndex.value += 1
}

function zoomOut() {
  if (zoomIndex.value > 0) zoomIndex.value -= 1
}

function rotateLeft() {
  rotation.value -= 90
}

function rotateRight() {
  rotation.value += 90
}

function resetView() {
  zoomIndex.value = 0
  rotation.value = 0
}
</script>

<template>
  <div
    :aria-busy="loading || undefined"
    class="bg-neutral-100 border border-neutral-200 p-3 flex flex-col items-center justify-center gap-2 min-h-40 rounded-lg text-xs"
  >
    <span v-if="loading" role="status" class="text-neutral-500">{{ loadingText }}</span>
    <div v-else-if="error || imageError" class="flex flex-col items-center gap-2 text-center">
      <span role="alert" class="text-rose-700">
        {{ error || 'Unable to render this image preview.' }}
      </span>
      <button
        type="button"
        class="px-3 py-1 rounded-lg border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-800 text-xs font-semibold cursor-pointer press"
        @click="emit('retry')"
      >
        Retry
      </button>
    </div>
    <template v-else-if="url">
      <div
        v-if="!isPdf"
        class="w-full flex flex-wrap items-center justify-between gap-2 pb-1 border-b border-neutral-200/80"
      >
        <div class="flex items-center gap-1">
          <button
            type="button"
            :disabled="zoomIndex === 0"
            aria-label="Zoom out"
            class="px-2 py-1 rounded-md border border-neutral-300 bg-white hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-neutral-700 font-semibold cursor-pointer press"
            @click="zoomOut"
          >
            <Icon icon="lucide:zoom-out" class="text-xs" aria-hidden="true" />
          </button>
          <span class="px-1.5 font-mono text-[11px] text-neutral-600 tabular-nums">
            {{ Math.round(zoom * 100) }}%
          </span>
          <button
            type="button"
            :disabled="zoomIndex === ZOOM_STEPS.length - 1"
            aria-label="Zoom in"
            class="px-2 py-1 rounded-md border border-neutral-300 bg-white hover:bg-neutral-50 disabled:opacity-40 disabled:cursor-not-allowed text-neutral-700 font-semibold cursor-pointer press"
            @click="zoomIn"
          >
            <Icon icon="lucide:zoom-in" class="text-xs" aria-hidden="true" />
          </button>
          <button
            type="button"
            aria-label="Rotate left"
            class="ml-1 px-2 py-1 rounded-md border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 font-semibold cursor-pointer press"
            @click="rotateLeft"
          >
            <Icon icon="lucide:rotate-ccw" class="text-xs" aria-hidden="true" />
          </button>
          <button
            type="button"
            aria-label="Rotate right"
            class="px-2 py-1 rounded-md border border-neutral-300 bg-white hover:bg-neutral-50 text-neutral-700 font-semibold cursor-pointer press"
            @click="rotateRight"
          >
            <Icon icon="lucide:rotate-cw" class="text-xs" aria-hidden="true" />
          </button>
          <button
            v-if="hasTransform"
            type="button"
            class="ml-1 px-2 py-1 text-[11px] font-semibold text-neutral-600 hover:text-neutral-900 cursor-pointer"
            @click="resetView"
          >
            Reset
          </button>
        </div>
        <a
          :href="url"
          target="_blank"
          rel="noopener"
          class="text-[11px] font-semibold text-neutral-700 hover:text-neutral-950 underline"
        >
          Open full size
        </a>
      </div>

      <iframe
        v-if="isPdf"
        :src="url"
        :title="title"
        class="w-full h-80 border border-neutral-200 bg-white rounded-lg"
      />
      <div
        v-else
        class="w-full max-h-96 overflow-auto flex items-center justify-center rounded-lg bg-white border border-neutral-200 p-2"
      >
        <img
          :src="url"
          :alt="alt"
          class="max-h-80 object-contain transition-transform duration-150"
          :style="{ transform: `scale(${zoom}) rotate(${rotation}deg)` }"
          @error="imageError = true"
        />
      </div>

      <a
        v-if="isPdf"
        :href="url"
        target="_blank"
        rel="noopener"
        class="text-[11px] font-semibold text-neutral-700 underline"
      >
        Open full size
      </a>
    </template>
  </div>
</template>
