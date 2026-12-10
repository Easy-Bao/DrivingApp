import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const NotificationsPage({super.key, this.now}) extends StatelessWidget {
  final DateTime Function()? now;

  @override
  Widget build(BuildContext context) {
    final cubit = BlocProvider.of<NotificationsCubit>(context);
    return AppSecondaryPage(
      title: 'Notifications',
      onBack: () => context.pop(),
      child: BlocBuilder<NotificationsCubit, NotificationsState>(
        builder: (context, state) {
          final clock = (now ?? DateTime.now)();
          final colorScheme = context.colorScheme;
          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth < 360
                  ? AppLayout.pagePadding
                  : AppLayout.pagePaddingWide;
              return RefreshIndicator(
                color: colorScheme.onSurface,
                onRefresh: cubit.load,
                child: ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.md,
                    horizontalPadding,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    AnimatedSize(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      alignment: Alignment.topCenter,
                      child: state.errorMessage != null
                          ? Padding(
                              padding: const EdgeInsets.only(
                                bottom: AppSpacing.lg,
                              ),
                              child: AppErrorBanner(
                                message: state.errorMessage!,
                                onRetry: () => unawaited(cubit.load()),
                                onDismiss: cubit.dismissError,
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    AnimatedSize(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      alignment: Alignment.topCenter,
                      child: (state.hasUnread || state.hasMore)
                          ? Align(
                              alignment: Alignment.centerRight,
                              child: TextButton(
                                key: const ValueKey<String>(
                                  'driver-notifications-read-all',
                                ),
                                style: AppQuietInteraction.textButtonStyle(
                                  colorScheme,
                                ),
                                onPressed: () => unawaited(cubit.markAllRead()),
                                child: const Text('Mark all read'),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (state.isLoading && state.items.isEmpty)
                      const _NotificationsLoadingSkeleton()
                    else if (state.hasLoaded && state.items.isEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.xxxl),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            ExcludeSemantics(
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: colorScheme.surfaceContainerHighest,
                                  shape: BoxShape.circle,
                                ),
                                alignment: Alignment.center,
                                child: Icon(
                                  LucideIcons.bell,
                                  size: 22,
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            ),
                            const SizedBox(height: AppSpacing.md),
                            Text(
                              'No notifications yet.',
                              textAlign: TextAlign.center,
                              style: context.textStyles.bodyMedium?.copyWith(
                                color: colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    for (var i = 0; i < state.items.length; i++) ...[
                      _NotificationRow(
                        notification: state.items[i],
                        timeLabel: notificationTimeLabel(
                          state.items[i].createdAt,
                          clock,
                        ),
                        onTap: () =>
                            unawaited(cubit.markRead(state.items[i].id)),
                      ),
                      if (i != state.items.length - 1)
                        Divider(
                          height: 1,
                          thickness: 1,
                          color: colorScheme.outlineVariant.withValues(
                            alpha: 0.65,
                          ),
                        ),
                    ],
                    if (state.hasMore)
                      Padding(
                        padding: const EdgeInsets.only(top: AppSpacing.lg),
                        child: OutlinedButton(
                          key: const ValueKey<String>(
                            'driver-notifications-more',
                          ),
                          style: AppQuietInteraction.outlinedButtonStyle(
                            context,
                          ),
                          onPressed: state.isLoadingMore
                              ? null
                              : () => unawaited(cubit.loadMore()),
                          child: state.isLoadingMore
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    semanticsLabel:
                                        'Loading older notifications',
                                  ),
                                )
                              : const Text('Show older'),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }
}

String notificationTimeLabel(DateTime? at, DateTime now) {
  if (at == null) return '';
  final age = now.difference(at);
  if (age.inMinutes < 1) return 'Just now';
  if (age.inHours < 1) return '${age.inMinutes} min ago';
  if (age.inDays < 1 && at.day == now.day) return '${age.inHours} h ago';
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final day = '${months[at.month - 1]} ${at.day}';
  return at.year == now.year ? day : '$day, ${at.year}';
}

class const _NotificationRow({
  required this.notification,
  required this.timeLabel,
  required this.onTap,
}) extends StatelessWidget {
  final DriverNotification notification;
  final String timeLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final unread = !notification.isRead;
    return Semantics(
      button: unread,
      label: unread ? 'Unread' : null,
      child: InkWell(
        onTap: unread ? onTap : null,
        enableFeedback: false,
        splashFactory: NoSplash.splashFactory,
        overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.xs,
              vertical: AppSpacing.md,
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: ExcludeSemantics(
                    child: AnimatedOpacity(
                      opacity: unread ? 1.0 : 0.0,
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      child: Container(
                        width: 8,
                        height: 8,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: textStyles.titleSmall?.copyWith(
                          fontWeight: unread
                              ? FontWeight.w600
                              : FontWeight.w500,
                          color: colorScheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        notification.body,
                        style: textStyles.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      if (timeLabel.isNotEmpty) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Text(
                          timeLabel,
                          style: textStyles.bodySmall?.tabular.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class const _NotificationsLoadingSkeleton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final hairlineColor = context.colorScheme.outlineVariant.withValues(
      alpha: 0.65,
    );
    return ExcludeSemantics(
      child: Skeletonizer.zone(
        key: const ValueKey<String>('driver-notifications-loading-skeleton'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var index = 0; index < 3; index++) ...[
              const Padding(
                padding: EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs,
                  vertical: AppSpacing.md,
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Bone.circle(size: 8),
                    ),
                    SizedBox(width: AppSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Bone.text(width: 150, fontSize: 14),
                          SizedBox(height: AppSpacing.xs),
                          Bone.multiText(lines: 2, fontSize: 13),
                          SizedBox(height: AppSpacing.xs),
                          Bone.text(width: 64, fontSize: 12),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (index != 2)
                Divider(height: 1, thickness: 1, color: hairlineColor),
            ],
          ],
        ),
      ),
    );
  }
}
