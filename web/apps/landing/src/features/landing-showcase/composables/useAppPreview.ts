import { computed, onScopeDispose, ref, watch, type Ref } from 'vue'
import {
  PREVIEW_BEATS,
  PREVIEW_STEPS,
  type PreviewBeat,
  type PreviewStep,
  type PreviewStepId,
} from '@/features/landing-showcase/data/appPreview'

function beatAt(index: number): PreviewBeat {
  const beat = PREVIEW_BEATS[index]
  if (!beat) throw new RangeError(`Unknown app preview beat ${index}`)
  return beat
}

function stepOf(id: PreviewStepId): PreviewStep {
  const step = PREVIEW_STEPS.find((candidate) => candidate.id === id)
  if (!step) throw new RangeError(`Unknown app preview step ${id}`)
  return step
}

function firstBeatOf(id: PreviewStepId): number {
  return PREVIEW_BEATS.findIndex((beat) => beat.step === id)
}

function restBeatOf(id: PreviewStepId): number {
  const { restBeat } = stepOf(id)
  return PREVIEW_BEATS.findIndex((beat) => beat.id === restBeat)
}

export function useAppPreview(isVisible: Readonly<Ref<boolean>>, startsStill = false) {
  const beatIndex = ref(startsStill ? restBeatOf('fare') : 0)
  const isPlaying = ref(!startsStill)
  const isRunning = computed(() => isPlaying.value && isVisible.value)

  const beat = computed(() => beatAt(beatIndex.value))
  const step = computed(() => stepOf(beat.value.step))
  const progress = computed(() => {
    const stepBeats = PREVIEW_BEATS.filter((candidate) => candidate.step === step.value.id)
    const total = stepBeats.reduce((sum, candidate) => sum + candidate.duration, 0)
    const before = stepBeats
      .slice(0, beatIndex.value - firstBeatOf(step.value.id))
      .reduce((sum, candidate) => sum + candidate.duration, 0)
    return { from: before / total, to: (before + beat.value.duration) / total }
  })

  let timer: ReturnType<typeof setTimeout> | undefined
  let startedAt = 0
  let remaining = beat.value.duration

  function clear() {
    clearTimeout(timer)
    timer = undefined
  }

  function hold() {
    if (timer === undefined) return
    clear()
    remaining = Math.max(0, remaining - (performance.now() - startedAt))
  }

  function resume() {
    clear()
    startedAt = performance.now()
    timer = setTimeout(() => show((beatIndex.value + 1) % PREVIEW_BEATS.length), remaining)
  }

  function show(index: number) {
    clear()
    beatIndex.value = index
    remaining = beatAt(index).duration
    if (isRunning.value) resume()
  }

  function showStep(id: PreviewStepId) {
    show(isPlaying.value ? firstBeatOf(id) : restBeatOf(id))
  }

  function togglePlaying() {
    isPlaying.value = !isPlaying.value
  }

  watch(isRunning, (running) => (running ? resume() : hold()), { immediate: true, flush: 'sync' })
  onScopeDispose(clear)

  return { beat, step, progress, isPlaying, isRunning, showStep, togglePlaying }
}
