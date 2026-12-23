import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/widgets/shell_status_banner.dart';

enum ActiveBookingBannerTone { active, matched, warning, error }

class const ActiveBookingBanner({
  required this.title,
  required this.subtitle,
  required this.tone,
  this.isLoading = false,
  this.icon = AppIcons.clock,
  this.vehicleType,
  this.illustration,
  this.actionLabel,
  this.onAction,
  this.onDismiss,
  this.announceLiveRegion = false,
  super.key,
}) extends StatelessWidget {
  final String title;
  final String subtitle;
  final ActiveBookingBannerTone tone;
  final bool isLoading;
  final IconData icon;
  final String? vehicleType;
  final AppIllustration? illustration;
  final String? actionLabel;
  final VoidCallback? onAction;
  final VoidCallback? onDismiss;
  final bool announceLiveRegion;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final semantic = context.semanticColors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    final Color indicatorColor = switch (tone) {
      ActiveBookingBannerTone.active => colors.primary,
      ActiveBookingBannerTone.matched => semantic.success,
      ActiveBookingBannerTone.warning => semantic.warning,
      ActiveBookingBannerTone.error => colors.error,
    };

    final illustration = this.illustration;
    final (Color badgeColor, Color iconColor) = switch (tone) {
      ActiveBookingBannerTone.active || ActiveBookingBannerTone.matched => (
        colors.surfaceContainerHighest,
        colors.onSurface,
      ),
      ActiveBookingBannerTone.warning => (
        semantic.warningContainer,
        semantic.onWarningContainer,
      ),
      ActiveBookingBannerTone.error => (
        colors.errorContainer,
        colors.onErrorContainer,
      ),
    };

    return ShellStatusBanner(
      inkWellKey: const Key('active-booking-banner'),
      title: title,
      subtitle: subtitle,
      icon: icon,
      picture: illustration == null
          ? AppVehiclePicture.of(vehicleType, width: 32)
          : AppIllustrationPicture(illustration, height: 36),
      badgeColor: illustration == null
          ? badgeColor
          : colors.surfaceContainerHighest,
      iconColor: iconColor,
      statusDotColor: indicatorColor,
      showSpinner: isLoading && !reduceMotion,
      actionLabel: actionLabel,
      onAction: onAction,
      onDismiss: onDismiss,
      dismissKey: const Key('active-booking-banner-dismiss'),
      dismissTooltip: 'Dismiss booking notice',
      announceLiveRegion: announceLiveRegion,
    );
  }
}
