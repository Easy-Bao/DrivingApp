import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/src/legal_document.dart';

class const AppTermsOfServicePage({
  super.key,
  required this.onBack,
  this.supportEmail,
}) extends StatelessWidget {
  final VoidCallback onBack;
  final String? supportEmail;

  static const sections = <LegalSection>[
    (
      title: 'Your account',
      body:
          'You must be old enough to enter a binding agreement where you live. '
          'Give your real name, email and phone number, keep them current, and '
          'keep your password private. An account is for one person and may not '
          'be shared, sold or transferred.',
    ),
    (
      title: 'How rides work',
      body:
          'RideCo is a service of FourLoop that connects passengers with '
          'independent drivers. A passenger '
          'requests a trip and proposes a fare; drivers can accept it or offer '
          'another. A ride is confirmed only when both sides agree in the app. '
          'Drivers are responsible for the rides they provide.',
    ),
    (
      title: 'Fares and cash payment',
      body:
          'The fare agreed in the app is the fare for that trip. Passengers pay '
          'the driver that amount in cash at the end of the ride, and the '
          'driver keeps all of it. Drivers buy credits in the app, and each '
          'booking they accept uses some of those credits.',
    ),
    (
      title: 'Cancellations and no-shows',
      body:
          'Cancel from the trip screen as early as you can. Repeated late '
          'cancellations, no-shows or unpaid fares may limit or end your access '
          'to RideCo.',
    ),
    (
      title: 'Conduct and safety',
      body:
          'Treat everyone with respect and follow traffic and local laws. No '
          'harassment, discrimination, violence, or travel with prohibited '
          'items. Drivers must hold a valid licence, vehicle registration and '
          'insurance and keep their documents current. RideCo is not an '
          'emergency service: in an emergency, call your local emergency number.',
    ),
    (
      title: 'Messages, pictures and reports',
      body:
          'Trip chat is for arranging the ride. Do not send abusive, explicit '
          'or unlawful content. When a safety report is made, the trip details '
          'and messages involved may be reviewed to decide what action to take.',
    ),
    (
      title: 'Ratings and reviews',
      body:
          'Rate and review only the trip you took, honestly and without '
          'personal attacks. Reviews that are abusive or unrelated to the trip '
          'may be removed.',
    ),
    (
      title: 'Suspension and account deletion',
      body:
          'Accounts that break these terms or put others at risk may be '
          'suspended. You can delete your account at any time under Account, '
          'Security. Trip and payment records are then kept without your '
          'personal details, as the Privacy Policy explains.',
    ),
    (
      title: 'Limits of responsibility',
      body:
          'Availability depends on location, network coverage and drivers '
          'nearby, and the service may change or be interrupted. To the extent '
          'the law allows, RideCo is not liable for indirect or consequential '
          'losses from using the service. Nothing in these terms limits rights '
          'that the law does not allow to be limited.',
    ),
    (
      title: 'Changes to these terms',
      body:
          'Updated terms are shown in the app before they take effect, with a '
          'new effective date. Using RideCo after that date means you accept '
          'the updated terms.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return LegalDocumentPage(
      pageTitle: 'Terms of Service',
      heading: 'RideCo Terms of Service',
      sections: sections,
      onBack: onBack,
      supportEmail: supportEmail,
    );
  }
}
