import type { IllustrationName } from '@web/ui/atoms/AppIllustration.vue'

interface TitledText {
  title: string
  text: string
}

export const DRIVER_REASONS: TitledText[] = [
  {
    title: 'Keep the whole fare',
    text: 'Passengers pay you in cash. There is no commission on trips.',
  },
  {
    title: 'Start with 100 free credits',
    text: 'Each booking uses 5 credits, so your first 20 bookings are covered.',
  },
  {
    title: 'Know the trip first',
    text: 'Every request shows the fare and the route. You choose to accept or decline.',
  },
]

export const DRIVER_VEHICLES: (TitledText & { illustration: IllustrationName })[] = [
  { title: 'Bao Bao', text: 'Covered, with seats in the back.', illustration: 'baoBao' },
  { title: 'Tricycle', text: 'A motorcycle with a passenger cab.', illustration: 'tricycle' },
]

export const DRIVER_APP_BENEFITS: TitledText[] = [
  {
    title: 'Drive when you want',
    text: 'Go online to get requests, and offline when you are done for the day.',
  },
  {
    title: 'Fill your seats',
    text: 'Take more than one booking at a time while you still have free seats.',
  },
  {
    title: 'Find your passenger',
    text: 'See the pickup on the map, and call or message them from the app.',
  },
  {
    title: 'Track your earnings',
    text: 'See what you made by day, week or month.',
  },
  {
    title: 'Build your rating',
    text: 'Passengers rate each trip, and Performance shows how you are doing.',
  },
  {
    title: 'Stay safe',
    text: 'Report a problem or end a trip for safety from the trip screen.',
  },
]

export const DRIVER_REQUIREMENTS: TitledText[] = [
  {
    title: 'Driver’s license',
    text: 'The front of the card. The name must match your account.',
  },
  {
    title: 'Vehicle papers',
    text: 'Your OR/CR. The plate number must match your vehicle.',
  },
  {
    title: 'Vehicle photo',
    text: 'The whole vehicle in daylight, with the plate easy to read.',
  },
  {
    title: 'Face photo',
    text: 'Taken in good light, without sunglasses, a cap or a mask.',
  },
]

export const DRIVER_STEPS: TitledText[] = [
  { title: 'Create your account', text: 'Get the driver app and confirm your email.' },
  { title: 'Send your photos', text: 'Add your vehicle and upload the four photos.' },
  { title: 'Get approved', text: 'We check each photo and notify you.' },
  { title: 'Go online', text: 'Requests from nearby passengers start coming in.' },
]
