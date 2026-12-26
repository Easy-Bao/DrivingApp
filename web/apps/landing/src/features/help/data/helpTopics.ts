export type HelpAudienceId = 'passengers' | 'drivers'

export interface HelpTopic {
  question: string
  steps?: string[]
  answer?: string
  keywords?: string
  isAskedBeforeJoining?: boolean
}

export interface HelpGroup {
  title: string
  topics: HelpTopic[]
}

export interface HelpAudience {
  id: HelpAudienceId
  label: string
  groups: HelpGroup[]
}

const PASSENGER_GROUPS: HelpGroup[] = [
  {
    title: 'Booking',
    topics: [
      {
        question: 'How do I book a ride?',
        steps: [
          'Set your pickup and destination.',
          'Check the fare. You can change your offer, add a tip or use a discount.',
          'Choose a nearby driver and tap Request driver.',
          'Confirm the ride when the driver accepts.',
        ],
        keywords: 'request trip tricycle bao bao tuktuk',
      },
      {
        question: 'How many people can ride together?',
        answer:
          'Up to 5. Set the number of passengers before you book, and the total fare updates with it.',
        keywords: 'group seats companions family',
      },
    ],
  },
  {
    title: 'Fares and payment',
    topics: [
      {
        question: 'How do I pay?',
        answer:
          'Pay your driver in cash at the end of the ride. The agreed fare is on the trip screen and in Activity.',
        keywords: 'money price cost gcash card receipt',
      },
      {
        question: 'Is there a discount for students, seniors and PWDs?',
        answer: 'Yes. Set Discount before you book, then show a valid ID to your driver.',
        keywords: 'fare id student senior citizen disability',
      },
    ],
  },
  {
    title: 'Cancellations',
    topics: [
      {
        question: 'How do I cancel a ride?',
        answer:
          'Open the trip and tap Cancel ride. Cancelling in the first 2 minutes after a driver accepts does not count against you.',
        keywords: 'stop change mind',
      },
      {
        question: 'Why is my booking paused?',
        answer:
          'Booking pauses for 30 minutes after 3 late cancellations in 24 hours. Each one after that doubles the wait, up to 24 hours.',
        keywords: 'blocked cannot book cancel',
      },
    ],
  },
  {
    title: 'Safety and lost items',
    topics: [
      {
        question: 'I left something in the vehicle',
        answer:
          'Open the trip in Activity and tap Report a lost item. You can do this for 7 days after the trip.',
        keywords: 'lost forgot phone bag wallet item',
      },
      {
        question: 'How do I report a problem with a driver?',
        answer:
          'In an emergency, call 911 first. During a ride, tap Report issue on the trip screen. After a ride, open it in Activity and tap Report an issue.',
        keywords: 'safety accident harassment complaint unsafe',
      },
    ],
  },
  {
    title: 'Your account',
    topics: [
      {
        question: 'How do I change my password?',
        answer: 'Open Account and tap Change password.',
        keywords: 'security sign in login',
      },
      {
        question: 'How do I delete my account?',
        answer:
          'Open Account and tap Delete account. Your personal details are removed, and trip records are kept without them.',
        keywords: 'remove close data',
      },
    ],
  },
]

const DRIVER_GROUPS: HelpGroup[] = [
  {
    title: 'Getting started',
    topics: [
      {
        question: 'How do I start getting ride requests?',
        answer:
          'Go online from the Dashboard once your documents are approved and your vehicle information is set. Keep location on so nearby requests reach you.',
        keywords: 'online offline bookings no rides',
      },
      {
        question: 'Why are my documents still pending?',
        isAskedBeforeJoining: true,
        answer:
          'Every document is checked before you can drive. Upload clear, current copies. A new upload replaces the pending one of the same type.',
        keywords: 'license registration approval verify rejected',
      },
      {
        question: 'How do I accept a ride?',
        answer:
          'Each request shows the fare and the route. Tap Accept ride or Decline. The ride is yours once the passenger confirms.',
        keywords: 'request booking offer fare',
      },
    ],
  },
  {
    title: 'Fares and credits',
    topics: [
      {
        question: 'How do I get paid?',
        isAskedBeforeJoining: true,
        answer: 'Collect the agreed fare in cash at the end of the trip. You keep all of it.',
        keywords: 'earnings money commission',
      },
      {
        question: 'What are credits?',
        isAskedBeforeJoining: true,
        answer:
          'Credits pay for your bookings. Each booking you accept uses 5 credits, and new drivers start with 100.',
        keywords: 'balance fee cost',
      },
      {
        question: 'How do I top up credits?',
        isAskedBeforeJoining: true,
        steps: [
          'Open Account, then Credits, and tap Top up.',
          'Choose from 50 to 5,000 credits.',
          'Scan the QR code with your bank app, or transfer to the bank account shown.',
          'Upload your payment screenshot and tap Send for review.',
        ],
        answer: 'Your credits are added once the payment is confirmed.',
        keywords: 'buy load pay bank receipt',
      },
    ],
  },
  {
    title: 'Cancellations',
    topics: [
      {
        question: 'What happens if I cancel a ride?',
        isAskedBeforeJoining: true,
        answer:
          'Cancelling costs 10 credits unless it is for your safety. They are returned if a review clears you.',
        keywords: 'penalty refund no show',
      },
    ],
  },
  {
    title: 'Safety',
    topics: [
      {
        question: 'How do I report a problem with a passenger?',
        answer: 'In an emergency, call 911 first. Then open the trip and tap Report an issue.',
        keywords: 'safety accident harassment complaint unsafe',
      },
    ],
  },
  {
    title: 'Your account',
    topics: [
      {
        question: 'How do I change my password?',
        answer: 'Open Account and tap Change password.',
        keywords: 'security sign in login',
      },
      {
        question: 'How do I delete my account?',
        answer: 'Finish any trip in progress, then email support.',
        keywords: 'remove close data',
      },
    ],
  },
]

export const HELP_AUDIENCES: HelpAudience[] = [
  { id: 'passengers', label: 'Passengers', groups: PASSENGER_GROUPS },
  { id: 'drivers', label: 'Drivers', groups: DRIVER_GROUPS },
]

export const JOINING_TOPICS: HelpTopic[] = DRIVER_GROUPS.flatMap((group) => group.topics).filter(
  (topic) => topic.isAskedBeforeJoining,
)
