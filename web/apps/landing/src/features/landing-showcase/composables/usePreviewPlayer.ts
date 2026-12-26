import { computed, onScopeDispose, ref, watch, type Ref } from 'vue'
import type { PreviewScript } from '@/features/landing-showcase/data/previewScript'

export function usePreviewPlayer<StepId extends string, BeatId extends string>(
  script: PreviewScript<StepId, BeatId>,
  isVisible: Readonly<Ref<boolean>>,
  startsStill = false,
) {
  const { steps, beats } = script

  function beatAt(index: number) {
    const beat = beats[index]
    if (!beat) throw new RangeError(`Unknown app preview beat ${index}`)
    return beat
  }

  function stepOf(id: StepId) {
    const step = steps.find((candidate) => candidate.id === id)
    if (!step) throw new RangeError(`Unknown app preview step ${id}`)
    return step
  }

  function firstBeatOf(id: StepId): number {
    return beats.findIndex((beat) => beat.step === id)
  }

  function restBeatOf(id: StepId): number {
    const { restBeat } = stepOf(id)
    return beats.findIndex((beat) => beat.id === restBeat)
  }

  const beatIndex = ref(startsStill ? restBeatOf(beatAt(0).step) : 0)
  const isPlaying = ref(!startsStill)
  const isRunning = computed(() => isPlaying.value && isVisible.value)

  const beat = computed(() => beatAt(beatIndex.value))
  const step = computed(() => stepOf(beat.value.step))
  const progress = computed(() => {
    const stepBeats = beats.filter((candidate) => candidate.step === step.value.id)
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
    timer = setTimeout(() => show((beatIndex.value + 1) % beats.length), remaining)
  }

  function show(index: number) {
    clear()
    beatIndex.value = index
    remaining = beatAt(index).duration
    if (isRunning.value) resume()
  }

  function showStep(id: StepId) {
    show(isPlaying.value ? firstBeatOf(id) : restBeatOf(id))
  }

  function togglePlaying() {
    isPlaying.value = !isPlaying.value
  }

  watch(isRunning, (running) => (running ? resume() : hold()), { immediate: true, flush: 'sync' })
  onScopeDispose(clear)

  return { beat, step, progress, isPlaying, isRunning, showStep, togglePlaying }
}
