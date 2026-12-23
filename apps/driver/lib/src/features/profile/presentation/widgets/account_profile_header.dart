import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/widgets/driver_avatar.dart';
import 'package:material_ui/material_ui.dart';

class const AccountProfileHeader({
  super.key,
  required this.account,
  required this.onTap,
}) extends StatelessWidget {
  final AccountSnapshot account;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayName = account.name.isEmpty ? 'Driver' : account.name;
    final contact = account.phone.trim().isNotEmpty
        ? account.phone.trim()
        : account.email.trim();
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;

    return Semantics(
      button: true,
      label: '$displayName. View personal details',
      onTap: onTap,
      excludeSemantics: true,
      child: AppPressable(
        child: AppSurfaceCard(
          color: colorScheme.surfaceContainerHighest,
          showBorder: false,
          padding: EdgeInsets.zero,
          child: InkWell(
            key: const ValueKey<String>('driver-profile-summary'),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            splashColor: Colors.transparent,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.lg),
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: DriverAvatar(
                      key: const ValueKey<String>('driver-profile-avatar'),
                      size: 56,
                      child: Container(
                        decoration: BoxDecoration(
                          color: context.colorScheme.primary,
                          shape: BoxShape.circle,
                        ),
                        alignment: Alignment.center,
                        padding: const EdgeInsets.all(AppSpacing.sm),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            account.initials.isEmpty ? 'D' : account.initials,
                            style: textStyles.titleLarge?.copyWith(
                              color: context.colorScheme.onPrimary,
                              letterSpacing: -0.3,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.lg),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          displayName,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: textStyles.titleLarge?.copyWith(
                            letterSpacing: -0.3,
                            color: colorScheme.onSurface,
                          ),
                        ),
                        if (contact.isNotEmpty) ...[
                          const SizedBox(height: 2),
                          Text(
                            contact,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: textStyles.bodyMedium?.tabular.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(width: AppSpacing.sm),
                  ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.chevronRight,
                      size: 18,
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
