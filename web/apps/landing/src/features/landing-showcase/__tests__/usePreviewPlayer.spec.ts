import { afterEach, beforeEach, describe, expect, it, vi } from 'vitest'
import { effectScope, ref, type EffectScope } from 'vue'
import { usePreviewPlayer } from '@/features/landing-showcase/composables/usePreviewPlayer'
import { PASSENGER_PREVIEW } from '@/features/landing-showcase/data/appPreview'

describe('usePreviewPlayer', () => {
  let scope: EffectScope

  beforeEach(() => {
    vi.useFakeTimers()
    scope = effectScope()
  })

  afterEach(() => {
    scope.stop()
    vi.useRealTimers()
  })

  function start(isVisible = ref(true), startsStill = false) {
    return scope.run(() => usePreviewPlayer(PASSENGER_PREVIEW, isVisible, startsStill))!
  }

  it('plays every beat in order and starts again', () => {
    const preview = start()
    const seen = PASSENGER_PREVIEW.beats.map((beat) => {
      const id = preview.beat.value.id
      vi.advanceTimersByTime(beat.duration)
      return id
    })

    expect(seen).toEqual(PASSENGER_PREVIEW.beats.map((beat) => beat.id))
    expect(preview.beat.value.id).toBe('route')
  })

  it('waits while it is off screen and continues where it stopped', () => {
    const isVisible = ref(true)
    const preview = start(isVisible)

    vi.advanceTimersByTime(1500)
    isVisible.value = false
    vi.advanceTimersByTime(60_000)
    expect(preview.beat.value.id).toBe('route')

    isVisible.value = true
    vi.advanceTimersByTime(499)
    expect(preview.beat.value.id).toBe('route')
    vi.advanceTimersByTime(1)
    expect(preview.beat.value.id).toBe('passengers')
  })

  it('stays paused until the visitor plays it again', () => {
    const preview = start()
    preview.togglePlaying()
    vi.advanceTimersByTime(60_000)
    expect(preview.beat.value.id).toBe('route')

    preview.togglePlaying()
    vi.advanceTimersByTime(2000)
    expect(preview.beat.value.id).toBe('passengers')
  })

  it('jumps to the start of a step while playing', () => {
    const preview = start()
    preview.showStep('ride')
    expect(preview.beat.value.id).toBe('approach')
    vi.advanceTimersByTime(2600)
    expect(preview.beat.value.id).toBe('arrived')
  })

  it('starts still for reduced motion and shows a settled screen for each step', () => {
    const preview = start(ref(true), true)
    expect(preview.isPlaying.value).toBe(false)
    expect(preview.beat.value.id).toBe('passengers')

    preview.showStep('driver')
    expect(preview.beat.value.id).toBe('chosen')
    preview.showStep('rate')
    expect(preview.beat.value.id).toBe('rated')
    vi.advanceTimersByTime(60_000)
    expect(preview.beat.value.id).toBe('rated')
  })

  it('fills each step from start to end across its beats', () => {
    const preview = start()
    expect(preview.progress.value.from).toBe(0)
    preview.showStep('rate')
    vi.advanceTimersByTime(1100)
    expect(preview.beat.value.id).toBe('rated')
    expect(preview.progress.value.from).toBeCloseTo(1100 / 3900)
    expect(preview.progress.value.to).toBeCloseTo(1)
  })
})
