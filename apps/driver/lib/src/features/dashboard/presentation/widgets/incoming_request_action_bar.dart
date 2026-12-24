import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const IncomingRequestActionBar({
  super.key,
  required this.horizontalPadding,
  required this.awaitingAssignment,
  required this.submittingAccept,
  required this.submittingDecline,
  required this.canAccept,
  required this.canDecline,
  required this.onAccept,
  required this.onDecline,
  this.submittingWithdraw = false,
  this.onWithdraw,
}) extends StatelessWidget {
  final double horizontalPadding;
  final bool awaitingAssignment;
  final bool submittingAccept;
  final bool submittingDecline;
  final bool canAccept;
  final bool canDecline;
  final VoidCallback onAccept;
  final VoidCallback onDecline;
  final bool submittingWithdraw;
  final VoidCallback? onWithdraw;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final secondaryStyle = AppQuietInteraction.outlinedButtonStyle(context)
        .copyWith(
          backgroundColor: WidgetStatePropertyAll(
            colorScheme.surfaceContainerHighest,
          ),
          side: const WidgetStatePropertyAll(BorderSide.none),
        );
    final motion = AppMotion.resolveDuration(context, AppMotion.fast);

    return DecoratedBox(
      decoration: BoxDecoration(
        color: context.canvasColor,
        border: Border(top: BorderSide(color: colorScheme.outlineVariant)),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          AppSpacing.lg,
          horizontalPadding,
          AppSpacing.lg,
        ),
        child: AnimatedSize(
          duration: motion,
          curve: AppMotion.easeOut,
          alignment: Alignment.bottomCenter,
          child: AnimatedSwitcher(
            duration: motion,
            switchInCurve: AppMotion.easeOut,
            switchOutCurve: AppMotion.easeOutReverse,
            layoutBuilder: (currentChild, previousChildren) => Stack(
              alignment: Alignment.center,
              children: [
                for (final child in previousChildren)
                  IgnorePointer(child: child),
                ?currentChild,
              ],
            ),
            child: awaitingAssignment
                ? Column(
                    key: const ValueKey<bool>(true),
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const LinearProgressIndicator(minHeight: 3),
                      const SizedBox(height: AppSpacing.md),
                      Semantics(
                        liveRegion: true,
                        child: Text(
                          'Waiting for the passenger…',
                          textAlign: TextAlign.center,
                          style: textStyles.titleSmall?.copyWith(
                            color: colorScheme.onSurface,
                          ),
                        ),
                      ),
                      if (onWithdraw case final onWithdraw?) ...[
                        const SizedBox(height: AppSpacing.md),
                        OutlinedButton(
                          key: const ValueKey<String>(
                            'driver-request-withdraw',
                          ),
                          onPressed: submittingWithdraw ? null : onWithdraw,
                          style: secondaryStyle,
                          child: Text(
                            submittingWithdraw
                                ? 'Withdrawing…'
                                : 'Withdraw offer',
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ],
                  )
                : AppResponsiveActionRow(
                    key: const ValueKey<bool>(false),
                    primaryLabel: 'Accept ride',
                    secondaryLabel: 'Declining…',
                    primary: AppPressable(
                      enabled: canAccept,
                      child: FilledButton(
                        key: const ValueKey<String>('driver-request-accept'),
                        onPressed: canAccept ? onAccept : null,
                        style: AppQuietInteraction.filledButtonStyle(context),
                        child: Text(
                          submittingAccept ? 'Accepting…' : 'Accept ride',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                    secondary: AppPressable(
                      enabled: canDecline,
                      child: OutlinedButton(
                        key: const ValueKey<String>('driver-request-decline'),
                        onPressed: canDecline ? onDecline : null,
                        style: secondaryStyle,
                        child: Text(
                          submittingDecline ? 'Declining…' : 'Decline',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
