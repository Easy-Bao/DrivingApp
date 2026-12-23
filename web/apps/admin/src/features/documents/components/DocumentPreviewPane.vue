<script setup lang="ts">
import { computed, nextTick, ref, watch } from 'vue'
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
const frameRef = ref<HTMLElement | null>(null)

const isPdf = computed(() => props.contentType === 'application/pdf')
const zoom = computed(() => ZOOM_STEPS[zoomIndex.value] ?? 1)
const isSideways = computed(() => rotation.value % 180 !== 0)
const hasTransform = computed(() => zoomIndex.value > 0 || rotation.value % 360 !== 0)

watch(
  () => props.url,
  () => {
    zoomIndex.value = 0
    rotation.value = 0
    imageError.value = false
  },
)

watch(zoomIndex, async () => {
  await nextTick()
  const frame = frameRef.value
  if (!frame) return
  frame.scrollLeft = (frame.scrollWidth - frame.clientWidth) / 2
  frame.scrollTop = (frame.scrollHeight - frame.clientHeight) / 2
})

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
    class="w-full min-w-0 flex flex-col overflow-hidden rounded-lg border border-neutral-200 bg-neutral-50 text-xs"
    :class="isPdf ? 'h-[min(24rem,55dvh)]' : 'h-[min(18rem,40dvh)]'"
  >
    <span v-if="loading" role="status" class="m-auto text-neutral-500">{{ loadingText }}</span>
    <div
      v-else-if="error || imageError"
      class="m-auto flex flex-col items-center gap-2 p-3 text-center"
    >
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
        class="shrink-0 flex items-center justify-between gap-2 border-b border-neutral-200 bg-white px-1.5 py-1"
      >
        <div v-if="!isPdf" class="flex items-center">
          <button
            type="button"
            :disabled="zoomIndex === 0"
            aria-label="Zoom out"
            class="size-7 grid place-items-center rounded-md text-neutral-700 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="zoomOut"
          >
            <Icon icon="lucide:zoom-out" class="text-sm" aria-hidden="true" />
          </button>
          <span class="w-10 text-center font-mono text-[11px] text-neutral-600 tabular-nums">
            {{ Math.round(zoom * 100) }}%
          </span>
          <button
            type="button"
            :disabled="zoomIndex === ZOOM_STEPS.length - 1"
            aria-label="Zoom in"
            class="size-7 grid place-items-center rounded-md text-neutral-700 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="zoomIn"
          >
            <Icon icon="lucide:zoom-in" class="text-sm" aria-hidden="true" />
          </button>
          <button
            type="button"
            aria-label="Rotate left"
            class="size-7 grid place-items-center rounded-md text-neutral-700 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="rotateLeft"
          >
            <Icon icon="lucide:rotate-ccw" class="text-sm" aria-hidden="true" />
          </button>
          <button
            type="button"
            aria-label="Rotate right"
            class="size-7 grid place-items-center rounded-md text-neutral-700 hover:bg-neutral-100 disabled:opacity-40 disabled:cursor-not-allowed cursor-pointer press"
            @click="rotateRight"
          >
            <Icon icon="lucide:rotate-cw" class="text-sm" aria-hidden="true" />
          </button>
          <button
            v-if="hasTransform"
            type="button"
            class="h-7 px-1.5 text-[11px] font-semibold text-neutral-600 hover:text-neutral-900 cursor-pointer"
            @click="resetView"
          >
            Reset
          </button>
        </div>
        <a
          :href="url"
          target="_blank"
          rel="noopener"
          aria-label="Open full size"
          title="Open full size"
          class="ms-auto size-7 shrink-0 grid place-items-center rounded-md text-neutral-700 hover:bg-neutral-100 press"
        >
          <Icon icon="lucide:external-link" class="text-sm" aria-hidden="true" />
        </a>
      </div>

      <iframe v-if="isPdf" :src="url" :title="title" class="w-full flex-1 min-h-0 bg-white" />
      <div
        v-else
        ref="frameRef"
        dir="ltr"
        :tabindex="zoomIndex > 0 ? 0 : undefined"
        class="flex-1 min-h-0 overflow-auto"
      >
        <div
          class="relative [container-type:size]"
          :style="{ width: `${zoom * 100}%`, height: `${zoom * 100}%` }"
        >
          <img
            :src="url"
            :alt="alt"
            class="absolute left-1/2 top-1/2 max-w-none object-contain transition-transform duration-150 motion-reduce:transition-none"
            :class="isSideways ? 'w-[100cqh] h-[100cqw]' : 'w-[100cqw] h-[100cqh]'"
            :style="{ transform: `translate(-50%, -50%) rotate(${rotation}deg)` }"
            @error="imageError = true"
          />
        </div>
      </div>
    </template>
  </div>
</template>
