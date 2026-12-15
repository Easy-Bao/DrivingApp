import type { FaqArticle } from '@/features/support/types'

export const SEED_FAQS: readonly FaqArticle[] = [
  {
    id: 'FAQ-01',
    category: 'Fare Bidding',
    audience: 'Passenger',
    question: 'How does Pagadian fare bidding work before pickup?',
    answer:
      'Enter your pickup and Pagadian destination pin to view the suggested tariff floor. Nearby drivers send custom PHP bids within the 90-second session window (capped at 2.5x surge). Choose the bid you prefer to confirm pickup.',
    views: 4820,
    isPublished: true,
  },
  {
    id: 'FAQ-02',
    category: 'Driver Top-Ups',
    audience: 'Driver',
    question: 'Why must I maintain at least ₱50.00 in my prepaid driver wallet?',
    answer:
      'Passengers pay 100% of the trip fare directly in cash upon drop-off. A minimum ₱50.00 balance ensures the 15% commission deduction can clear automatically without locking you out of dispatch.',
    views: 3690,
    isPublished: true,
  },
  {
    id: 'FAQ-03',
    category: 'Driver Top-Ups',
    audience: 'Driver',
    question: 'How do I submit a GCash or Maya QRPh top-up receipt?',
    answer:
      'Open Wallet -> Top-Up Credits, transfer PHP to an active EasyRide Pagadian QRPh merchant code or BDO/BPI account, and upload your screenshot receipt plus reference number for operations approval.',
    views: 2910,
    isPublished: true,
  },
  {
    id: 'FAQ-04',
    category: 'Safety & SOS',
    audience: 'Passenger',
    question: 'What happens when the in-ride SOS button is pressed?',
    answer:
      'Live GPS coordinates inside Pagadian City are broadcast immediately to the EasyRide Emergency Desk alongside direct escalation lines to National 911 and Pagadian CDRRMO (062-925-0911).',
    views: 1540,
    isPublished: true,
  },
]
