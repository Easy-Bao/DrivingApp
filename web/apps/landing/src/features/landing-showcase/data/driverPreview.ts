import type { PreviewScript } from '@/features/landing-showcase/data/previewScript'

export type DriverPreviewStepId = 'request' | 'pickup' | 'trip' | 'paid'

export type DriverPreviewBeatId =
  | 'incoming'
  | 'accept'
  | 'waiting'
  | 'approach'
  | 'arrived'
  | 'leaving'
  | 'nearing'
  | 'collect'

export const DRIVER_PREVIEW: PreviewScript<DriverPreviewStepId, DriverPreviewBeatId> = {
  steps: [
    {
      id: 'request',
      label: 'Request',
      caption: 'See the fare and route before you accept.',
      restBeat: 'incoming',
    },
    {
      id: 'pickup',
      label: 'Pickup',
      caption: 'Follow the map to your passenger.',
      restBeat: 'approach',
    },
    {
      id: 'trip',
      label: 'Trip',
      caption: 'Drive them to the drop-off.',
      restBeat: 'leaving',
    },
    {
      id: 'paid',
      label: 'Paid',
      caption: 'Collect the cash and keep all of it.',
      restBeat: 'collect',
    },
  ],
  beats: [
    { id: 'incoming', step: 'request', duration: 2800 },
    { id: 'accept', step: 'request', duration: 700 },
    { id: 'waiting', step: 'request', duration: 1300 },
    { id: 'approach', step: 'pickup', duration: 2600 },
    { id: 'arrived', step: 'pickup', duration: 1300 },
    { id: 'leaving', step: 'trip', duration: 1700 },
    { id: 'nearing', step: 'trip', duration: 1700 },
    { id: 'collect', step: 'paid', duration: 3600 },
  ],
}

export const PREVIEW_PASSENGER_NAME = 'Mia'
