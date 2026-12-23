import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class TripEndedDialog extends StatelessWidget {
  const TripEndedDialog({
    super.key,
    required this.title,
    required this.message,
    this.picture,
  });

  final String title;
  final String message;
  final Widget? picture;

  @override
  Widget build(BuildContext context) {
    return AppConfirmDialog(
      title: title,
      message: message,
      picture: picture,
      confirmLabel: 'Back to dispatch',
      tone: AppConfirmDialogTone.warning,
      canPop: false,
      onConfirm: () => Navigator.of(context).pop(),
    );
  }
}
