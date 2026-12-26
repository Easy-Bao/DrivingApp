export interface HelpTopic {
  question: string
  answer: string
}

export const PASSENGER_HELP_TOPICS: HelpTopic[] = [
  {
    question: 'How do I book a ride?',
    answer:
      'Set your pickup and destination, choose a fare, and send the request. Drivers nearby can accept your fare or offer another. Pick the offer you want to confirm the ride.',
  },
  {
    question: 'How do I pay?',
    answer:
      'Pay the driver the agreed fare in cash at the end of the ride. The amount is shown on the trip screen and in your activity.',
  },
  {
    question: 'How do I cancel a ride?',
    answer:
      'Open the trip screen and tap Cancel. Cancel as early as you can, especially once a driver is on the way.',
  },
  {
    question: 'I left something in the car',
    answer:
      'Open the trip in your activity to see the driver and vehicle, then email support with the trip date and time so we can help.',
  },
  {
    question: 'How do I report a safety problem?',
    answer:
      'In an emergency, call your local emergency number first. Then email support with the trip date and what happened.',
  },
  {
    question: 'How do I change my password or delete my account?',
    answer: 'Open Account and choose Change password or Delete account.',
  },
]

export const DRIVER_HELP_TOPICS: HelpTopic[] = [
  {
    question: 'How do I start getting ride requests?',
    answer:
      'Make sure your documents are approved and your vehicle details are set, then go online from the dashboard. Keep location access on so nearby requests reach you.',
  },
  {
    question: 'How do offers work?',
    answer:
      'Each request shows the fare the passenger proposed. Accept it, or offer a different fare. The ride is confirmed when the passenger picks your offer.',
  },
  {
    question: 'How do I get paid?',
    answer:
      'Collect the agreed fare in cash at the end of the trip and keep all of it. Each booking you accept uses credits, which you can top up from Credits.',
  },
  {
    question: 'Why are my documents still pending?',
    answer:
      'Documents are checked before you can drive. Upload clear, current copies; a new upload replaces the pending one of the same type.',
  },
  {
    question: 'How do I report a safety problem?',
    answer:
      'In an emergency, call your local emergency number first. You can also report a passenger from the trip screen, or email support with the trip date and what happened.',
  },
  {
    question: 'How do I change my password or delete my account?',
    answer:
      'Open Account and choose Change password. To delete your account, finish any trip in progress, then email support.',
  },
]
