export interface PreviewStep<StepId extends string, BeatId extends string> {
  id: StepId
  label: string
  caption: string
  restBeat: BeatId
}

export interface PreviewBeat<StepId extends string, BeatId extends string> {
  id: BeatId
  step: StepId
  duration: number
}

export interface PreviewScript<StepId extends string, BeatId extends string> {
  steps: readonly PreviewStep<StepId, BeatId>[]
  beats: readonly PreviewBeat<StepId, BeatId>[]
}
