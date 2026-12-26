export type PreviewStepId = 'fare' | 'driver' | 'ride' | 'rate'

export type PreviewBeatId =
  | 'route'
  | 'passengers'
  | 'book'
  | 'nearby'
  | 'chosen'
  | 'requested'
  | 'approach'
  | 'arrived'
  | 'leaving'
  | 'nearing'
  | 'completed'
  | 'rated'

export interface PreviewStep {
  id: PreviewStepId
  label: string
  caption: string
  restBeat: PreviewBeatId
}

export interface PreviewBeat {
  id: PreviewBeatId
  step: PreviewStepId
  duration: number
}

export const PREVIEW_STEPS: readonly PreviewStep[] = [
  {
    id: 'fare',
    label: 'Fare',
    caption: 'See the full fare before you book.',
    restBeat: 'passengers',
  },
  {
    id: 'driver',
    label: 'Driver',
    caption: 'Choose who picks you up.',
    restBeat: 'chosen',
  },
  {
    id: 'ride',
    label: 'Ride',
    caption: 'Follow your ride on the map.',
    restBeat: 'approach',
  },
  {
    id: 'rate',
    label: 'Rate',
    caption: 'Pay in cash, then rate your ride.',
    restBeat: 'rated',
  },
]

export const PREVIEW_BEATS: readonly PreviewBeat[] = [
  { id: 'route', step: 'fare', duration: 2000 },
  { id: 'passengers', step: 'fare', duration: 2000 },
  { id: 'book', step: 'fare', duration: 700 },
  { id: 'nearby', step: 'driver', duration: 1400 },
  { id: 'chosen', step: 'driver', duration: 1300 },
  { id: 'requested', step: 'driver', duration: 1300 },
  { id: 'approach', step: 'ride', duration: 2600 },
  { id: 'arrived', step: 'ride', duration: 1200 },
  { id: 'leaving', step: 'ride', duration: 1700 },
  { id: 'nearing', step: 'ride', duration: 1700 },
  { id: 'completed', step: 'rate', duration: 1100 },
  { id: 'rated', step: 'rate', duration: 2800 },
]

export const PREVIEW_TRIP = {
  pickup: 'Agora Public Market',
  dropoff: 'Dao Capitol',
  farePerPassengerPhp: 54,
  passengers: 2,
} as const

export const PREVIEW_DRIVERS = [
  { name: 'Ramon', distance: '300 m away', vehicle: 'tricycle' },
  { name: 'Elena', distance: '600 m away', vehicle: 'baoBao' },
  { name: 'Jun', distance: '900 m away', vehicle: 'tricycle' },
] as const

export function formatPreviewFare(amountPhp: number): string {
  return `₱${amountPhp.toFixed(2)}`
}
