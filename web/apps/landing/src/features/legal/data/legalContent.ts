export interface LegalSection {
  title: string
  body: string
}

export const LEGAL_EFFECTIVE_DATE = 'December 26, 2026'

export const TERMS_SECTIONS: LegalSection[] = [
  {
    title: 'Your account',
    body: 'You must be old enough to enter a binding agreement where you live. Give your real name, email and phone number, keep them current, and keep your password private. An account is for one person and may not be shared, sold or transferred.',
  },
  {
    title: 'How rides work',
    body: 'RideCo is a service of FourLoop that connects passengers with independent drivers. A passenger requests a trip and proposes a fare; drivers can accept it or offer another. A ride is confirmed only when both sides agree in the app. Drivers are responsible for the rides they provide.',
  },
  {
    title: 'Fares and cash payment',
    body: 'The fare agreed in the app is the fare for that trip. Passengers pay the driver that amount in cash at the end of the ride, and the driver keeps all of it. Drivers buy credits in the app, and each booking they accept uses some of those credits.',
  },
  {
    title: 'Cancellations and no-shows',
    body: 'Cancel from the trip screen as early as you can. Repeated late cancellations, no-shows or unpaid fares may limit or end your access to RideCo.',
  },
  {
    title: 'Conduct and safety',
    body: 'Treat everyone with respect and follow traffic and local laws. No harassment, discrimination, violence, or travel with prohibited items. Drivers must hold a valid licence, vehicle registration and insurance and keep their documents current. RideCo is not an emergency service: in an emergency, call your local emergency number.',
  },
  {
    title: 'Messages, pictures and reports',
    body: 'Trip chat is for arranging the ride. Do not send abusive, explicit or unlawful content. When a safety report is made, the trip details and messages involved may be reviewed to decide what action to take.',
  },
  {
    title: 'Ratings and reviews',
    body: 'Rate and review only the trip you took, honestly and without personal attacks. Reviews that are abusive or unrelated to the trip may be removed.',
  },
  {
    title: 'Suspension and account deletion',
    body: 'Accounts that break these terms or put others at risk may be suspended. Passengers can delete their account at any time under Account, Security. Drivers can ask support to delete theirs. Trip and payment records are then kept without your personal details, as the Privacy Policy explains.',
  },
  {
    title: 'Limits of responsibility',
    body: 'Availability depends on location, network coverage and drivers nearby, and the service may change or be interrupted. To the extent the law allows, RideCo is not liable for indirect or consequential losses from using the service. Nothing in these terms limits rights that the law does not allow to be limited.',
  },
  {
    title: 'Changes to these terms',
    body: 'Updated terms are posted on this page before they take effect, with a new effective date. Using RideCo after that date means you accept the updated terms.',
  },
]

export const PRIVACY_SECTIONS: LegalSection[] = [
  {
    title: 'What we collect',
    body: 'Your name, email address and phone number, and your password, which is stored only in a protected, non-reversible form. Profile details you choose to add, such as a photo, gender or address. For drivers: vehicle type, plate number, and the licence and registration documents sent for verification.',
  },
  {
    title: 'Location',
    body: 'Passengers: pickup and drop-off places, and your location while you book and during a trip. Drivers: your location while you are online and during trips, including in the background when you allow it, so nearby requests reach you and passengers can follow the trip. Turning location off in your device settings stops these features.',
  },
  {
    title: 'Trips and messages',
    body: 'Trip requests, offers, fares, cash payments recorded, ratings, reviews, safety reports, and the messages and pictures sent in trip chat.',
  },
  {
    title: 'How it is used',
    body: 'To match passengers with drivers, show routes and arrival times, record fares and credit top ups, verify drivers, keep people safe, handle reports, prevent fraud and abuse, send sign-in codes, and keep the apps working reliably.',
  },
  {
    title: 'Who can see it',
    body: 'During a trip, the passenger and driver see each other by first name, and the passenger sees the vehicle, plate and live driver location. Reviews show the first name and last initial of the reviewer. Providers that run maps, email delivery, crash reporting and hosting process data on our behalf. Personal data is never sold.',
  },
  {
    title: 'Security',
    body: 'Data is sent over encrypted connections, passwords are never stored in readable form, and access to personal data is limited to what running the service requires.',
  },
  {
    title: 'How long it is kept',
    body: 'Data is kept while your account is open. When you delete your account, your name, email, phone number, password, profile details, photo and notifications are removed, and your name is taken off the reviews you wrote. Trip, payment and review records are kept without those details for accounting, safety and legal reasons, and driver documents are kept as verification records.',
  },
  {
    title: 'Your choices',
    body: 'Update your profile from Account. Change your email or password under Account, Security. Passengers can delete their account there, and drivers can ask support to delete theirs. You can also ask support for a copy of your data or for a correction.',
  },
]
