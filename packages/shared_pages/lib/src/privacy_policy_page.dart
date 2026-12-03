import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/src/legal_document.dart';

class const AppPrivacyPolicyPage({
  super.key,
  required this.onBack,
  this.supportEmail,
}) extends StatelessWidget {
  final VoidCallback onBack;
  final String? supportEmail;

  static const sections = <LegalSection>[
    (
      title: 'What we collect',
      body:
          'Your name, email address and phone number, and your password, which '
          'is stored only in a protected, non-reversible form. Profile details '
          'you choose to add, such as a photo, gender or address. For drivers: '
          'vehicle type, plate number, and the licence and registration '
          'documents sent for verification.',
    ),
    (
      title: 'Location',
      body:
          'Passengers: pickup and drop-off places, and your location while you '
          'book and during a trip. Drivers: your location while you are online '
          'and during trips, including in the background when you allow it, so '
          'nearby requests reach you and passengers can follow the trip. Turning '
          'location off in your device settings stops these features.',
    ),
    (
      title: 'Trips and messages',
      body:
          'Trip requests, offers, fares, cash payments recorded, ratings, '
          'reviews, safety reports, and the messages and pictures sent in trip '
          'chat.',
    ),
    (
      title: 'How it is used',
      body:
          'To match passengers with drivers, show routes and arrival times, '
          'record fares and service fees, verify drivers, keep people safe, '
          'handle reports, prevent fraud and abuse, send sign-in codes, and '
          'keep the apps working reliably.',
    ),
    (
      title: 'Who can see it',
      body:
          'During a trip, the passenger and driver see each other by first '
          'name, and the passenger sees the vehicle, plate and live driver '
          'location. Reviews show the first name and last initial of the '
          'reviewer. Providers that run maps, email delivery, crash reporting '
          'and hosting process data on our behalf. Personal data is never sold.',
    ),
    (
      title: 'Security',
      body:
          'Data is sent over encrypted connections, passwords are never stored '
          'in readable form, and access to personal data is limited to what '
          'running the service requires.',
    ),
    (
      title: 'How long it is kept',
      body:
          'Data is kept while your account is open. When you delete your '
          'account, your name, email, phone number, password, profile details, '
          'photo and notifications are removed, and your name is taken off the '
          'reviews you wrote. Trip, payment and review records are kept without '
          'those details for accounting, safety and legal reasons, and driver '
          'documents are kept as verification records.',
    ),
    (
      title: 'Your choices',
      body:
          'Update your profile from Account. Change your email or password, or '
          'delete your account, under Account, Security. You can also ask '
          'support for a copy of your data or for a correction.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LegalDocumentPage(
      pageTitle: 'Privacy Policy',
      heading: 'EasyRide Privacy Policy',
      sections: sections,
      onBack: onBack,
      supportEmail: supportEmail,
    );
  }
}
