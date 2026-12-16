import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/credits_routes.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const NotificationsPage({super.key, this.now, this.onOpenNotification})
    extends StatelessWidget {
  final DateTime Function()? now;
  final ValueChanged<DriverNotification>? onOpenNotification;

  static String? _destinationPath(String type) => switch (type) {
    'credit_top_up' => CreditsRoutes.fullCreditsPath,
    'document' => const DriverDocumentsRoute().location,
    _ => null,
  };

  void _handleTap(
    BuildContext context,
    NotificationsCubit cubit,
    DriverNotification notification,
  ) {
    if (!notification.isRead) {
      unawaited(cubit.markRead(notification.id));
    }
    final destination = _destinationPath(notification.type);
    if (destination == null) return;
    if (onOpenNotification case final callback?) {
      callback(notification);
      return;
    }
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      unawaited(router.push(destination));
    }
  }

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
                          ? _UnreadBar(
                              unreadCount: state.items
                                  .where((item) => !item.isRead)
                                  .length,
                              onMarkAllRead: () =>
                                  unawaited(cubit.markAllRead()),
                            )
                          : const SizedBox.shrink(),
                    ),
                    if (state.isLoading && state.items.isEmpty)
                      const _NotificationsLoadingSkeleton()
                    else if (state.hasLoaded && state.items.isEmpty)
                      const _NotificationsEmpty(),
                    for (final group in groupNotificationsByDay(
                      state.items,
                      clock,
                    )) ...[
                      _GroupLabel(group.label),
                      for (final notification in group.items)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _NotificationRow(
                            notification: notification,
                            timeLabel: notificationTimeLabel(
                              notification.createdAt,
                              clock,
                            ),
                            hasDestination:
                                _destinationPath(notification.type) != null,
                            onTap: () =>
                                _handleTap(context, cubit, notification),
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

typedef NotificationGroup = ({String label, List<DriverNotification> items});

List<NotificationGroup> groupNotificationsByDay(
  List<DriverNotification> items,
  DateTime now,
) {
  final today = <DriverNotification>[];
  final earlier = <DriverNotification>[];
  for (final item in items) {
    final at = item.createdAt?.toLocal();
    final isToday =
        at != null &&
        at.year == now.year &&
        at.month == now.month &&
        at.day == now.day;
    (isToday ? today : earlier).add(item);
  }
  return [
    if (today.isNotEmpty) (label: 'Today', items: today),
    if (earlier.isNotEmpty) (label: 'Earlier', items: earlier),
  ];
}

class const _UnreadBar({required this.unreadCount, required this.onMarkAllRead})
    extends StatelessWidget {
  final int unreadCount;
  final VoidCallback onMarkAllRead;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Row(
      children: [
        Expanded(
          child: Text(
            unreadCount == 0 ? '' : '$unreadCount unread',
            style: context.textStyles.bodyMedium?.tabular.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        TextButton(
          key: const ValueKey<String>('driver-notifications-read-all'),
          style: AppQuietInteraction.textButtonStyle(colorScheme),
          onPressed: onMarkAllRead,
          child: const Text('Mark all read'),
        ),
      ],
    );
  }
}

class const _GroupLabel(this.label) extends StatelessWidget {
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.md, bottom: AppSpacing.sm),
      child: Semantics(
        header: true,
        child: Text(
          label,
          style: context.textStyles.titleSmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: context.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}

class const _NotificationsEmpty() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Padding(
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
              child: AppIcon(
                AppIcons.bell,
                size: 22,
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'No notifications yet',
            textAlign: TextAlign.center,
            style: textStyles.titleMedium?.copyWith(
              fontWeight: FontWeight.w500,
              color: colorScheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            'Document reviews and account updates will show up here.',
            textAlign: TextAlign.center,
            style: textStyles.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }
}

class const _NotificationRow({
  required this.notification,
  required this.timeLabel,
  required this.hasDestination,
  required this.onTap,
}) extends StatelessWidget {
  final DriverNotification notification;
  final String timeLabel;
  final bool hasDestination;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final unread = !notification.isRead;
    final interactive = unread || hasDestination;
    final radius = BorderRadius.circular(AppRadius.lg);
    return Semantics(
      button: interactive,
      label: unread ? 'Unread' : null,
      child: AnimatedContainer(
        duration: AppMotion.resolveDuration(context, AppMotion.fast),
        curve: AppMotion.easeOut,
        decoration: BoxDecoration(
          color: unread
              ? colorScheme.primary.withValues(alpha: 0.06)
              : colorScheme.surfaceContainerLowest,
          borderRadius: radius,
          border: Border.all(
            color: unread
                ? colorScheme.primary.withValues(alpha: 0.25)
                : colorScheme.outlineVariant.withValues(alpha: 0.65),
          ),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: interactive ? onTap : null,
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
            borderRadius: radius,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: AppSize.minimumTouchTarget,
              ),
              child: Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (unread) ...[
                          Padding(
                            padding: const EdgeInsets.only(top: 6),
                            child: ExcludeSemantics(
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
                          const SizedBox(width: AppSpacing.sm),
                        ],
                        Expanded(
                          child: Text(
                            notification.title,
                            style: textStyles.titleSmall?.copyWith(
                              fontWeight: unread
                                  ? FontWeight.w600
                                  : FontWeight.w500,
                              color: colorScheme.onSurface,
                            ),
                          ),
                        ),
                        if (timeLabel.isNotEmpty) ...[
                          const SizedBox(width: AppSpacing.sm),
                          Text(
                            timeLabel,
                            style: textStyles.bodySmall?.tabular.copyWith(
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                        if (hasDestination) ...[
                          const SizedBox(width: AppSpacing.xs),
                          ExcludeSemantics(
                            child: AppIcon(
                              AppIcons.chevronRight,
                              size: 16,
                              color: colorScheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.body,
                      style: textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                  ],
                ),
              ),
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
    final colorScheme = context.colorScheme;
    return ExcludeSemantics(
      child: Skeletonizer.zone(
        key: const ValueKey<String>('driver-notifications-loading-skeleton'),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.only(
                top: AppSpacing.md,
                bottom: AppSpacing.sm,
              ),
              child: Bone.text(width: 56, fontSize: 14),
            ),
            for (var index = 0; index < 3; index++)
              Container(
                margin: const EdgeInsets.only(bottom: AppSpacing.sm),
                padding: const EdgeInsets.all(AppSpacing.md),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(AppRadius.lg),
                  border: Border.all(
                    color: colorScheme.outlineVariant.withValues(alpha: 0.65),
                  ),
                ),
                child: const Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Bone.text(width: 150, fontSize: 14)),
                        SizedBox(width: AppSpacing.sm),
                        Bone.text(width: 48, fontSize: 12),
                      ],
                    ),
                    SizedBox(height: AppSpacing.xs),
                    Bone.multiText(lines: 2, fontSize: 13),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
