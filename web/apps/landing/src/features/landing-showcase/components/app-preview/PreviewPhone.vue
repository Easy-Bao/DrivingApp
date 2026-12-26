<script setup lang="ts" generic="StepId extends string, BeatId extends string">
import { useInView } from 'motion-v'
import { ref } from 'vue'
import { usePreviewPlayer } from '@/features/landing-showcase/composables/usePreviewPlayer'
import type {
  PreviewBeat,
  PreviewScript,
  PreviewStep,
} from '@/features/landing-showcase/data/previewScript'

const props = defineProps<{
  script: PreviewScript<StepId, BeatId>
  label: string
}>()

defineSlots<{
  default(slot: { beat: PreviewBeat<StepId, BeatId>; step: PreviewStep<StepId, BeatId> }): unknown
}>()

const phone = ref<HTMLElement | null>(null)
const isVisible = useInView(phone, { amount: 0.3 })
const prefersStill =
  typeof window.matchMedia === 'function' &&
  window.matchMedia('(prefers-reduced-motion: reduce)').matches

const { beat, step, progress, isPlaying, isRunning, showStep, togglePlaying } = usePreviewPlayer(
  props.script,
  isVisible,
  prefersStill,
)
</script>

<template>
  <div class="preview-phone">
    <div
      ref="phone"
      class="rounded-[2.75rem] bg-neutral-950 p-2.5 shadow-[0_36px_80px_-24px_rgba(9,13,22,0.32),0_8px_24px_-8px_rgba(9,13,22,0.12)]"
      aria-hidden="true"
    >
      <div class="screen-window relative overflow-hidden rounded-[2.15rem] bg-white">
        <div class="screen" :class="{ 'is-held': !isRunning }">
          <slot :beat="beat" :step="step" />

          <div
            class="absolute inset-x-0 top-0 flex h-12 items-center justify-between px-7 text-[0.9375rem] font-bold text-neutral-950"
          >
            <span class="tabular-nums">9:41</span>
            <span class="text-[0.8125rem]">5G</span>
          </div>
          <span
            class="absolute top-3 left-1/2 h-6 w-24 -translate-x-1/2 rounded-full bg-neutral-950"
          />
        </div>
      </div>
    </div>

    <div class="mt-5 flex items-end gap-3">
      <div role="group" :aria-label="label" class="grid flex-1 grid-cols-4 gap-1.5">
        <button
          v-for="previewStep in script.steps"
          :key="previewStep.id"
          type="button"
          class="group rounded-md py-1.5 text-left text-xs transition-colors duration-150"
          :class="
            previewStep.id === step.id
              ? 'font-bold text-neutral-950'
              : 'text-neutral-500 hover:text-neutral-950'
          "
          :aria-current="previewStep.id === step.id ? 'step' : undefined"
          @click="showStep(previewStep.id)"
        >
          {{ previewStep.label }}
          <span class="mt-2 block h-[3px] overflow-hidden rounded-full bg-neutral-200">
            <span
              v-if="previewStep.id === step.id"
              :key="beat.id"
              class="step-fill"
              :class="{ 'is-held': !isRunning }"
              :style="{
                '--from': progress.from,
                '--to': progress.to,
                '--duration': `${beat.duration}ms`,
              }"
            />
          </span>
        </button>
      </div>
      <button
        type="button"
        class="-mb-2.5 grid size-10 shrink-0 place-items-center rounded-full text-neutral-700 transition-colors duration-150 hover:bg-neutral-100 hover:text-neutral-950"
        :aria-label="`${isPlaying ? 'Pause' : 'Play'} ${label.toLowerCase()}`"
        @click="togglePlaying"
      >
        <svg viewBox="0 0 24 24" class="w-4.5" fill="currentColor" aria-hidden="true">
          <path v-if="isPlaying" d="M7 5h3.5v14H7zM13.5 5H17v14h-3.5z" />
          <path
            v-else
            d="M8 5.2v13.6a.6.6 0 0 0 .9.5l10.6-6.8a.6.6 0 0 0 0-1L8.900 4.700a.6.6 0 0 0-.9.5Z"
          />
        </svg>
      </button>
    </div>
    <p class="mt-2.5 text-sm text-neutral-500">{{ step.caption }}</p>
  </div>
</template>

<style scoped>
.preview-phone {
  --screen-scale: 0.7;
  width: calc(390px * var(--screen-scale) + 1.25rem);
}

@media (min-width: 23rem) {
  .preview-phone {
    --screen-scale: 0.74;
  }
}

.screen-window {
  height: calc(760px * var(--screen-scale));
}

.screen {
  position: relative;
  width: 390px;
  height: 760px;
  transform: scale(var(--screen-scale));
  transform-origin: top left;
}

.screen.is-held :deep(*),
.step-fill.is-held {
  animation-play-state: paused !important;
}

.screen :deep(.preview-tap) {
  position: absolute;
  top: 50%;
  left: 50%;
  width: 44px;
  height: 44px;
  margin: -22px 0 0 -22px;
  border-radius: 999px;
  background: rgb(9 13 22 / 0.18);
  opacity: 0;
  animation: tap 520ms ease-out;
}

.screen :deep(.preview-tap-light) {
  background: rgb(255 255 255 / 0.35);
}

.step-fill {
  display: block;
  height: 100%;
  border-radius: inherit;
  background: currentColor;
  transform-origin: left;
  animation: step-fill var(--duration) linear both;
}

@keyframes tap {
  from {
    opacity: 1;
    transform: scale(0.5);
  }
  to {
    opacity: 0;
    transform: scale(1.25);
  }
}

@keyframes step-fill {
  from {
    transform: scaleX(var(--from));
  }
  to {
    transform: scaleX(var(--to));
  }
}

@media (prefers-reduced-motion: reduce) {
  .screen :deep(.preview-tap),
  .step-fill {
    animation: none;
  }
}
</style>
