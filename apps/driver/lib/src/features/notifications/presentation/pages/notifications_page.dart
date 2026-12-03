import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';

class const NotificationsPage({super.key, this.now}) extends StatelessWidget {
  /// Fixes the clock for tests.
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
          return RefreshIndicator(
            color: context.colorScheme.onSurface,
            onRefresh: cubit.load,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(
                parent: ClampingScrollPhysics(),
              ),
              padding: const EdgeInsets.fromLTRB(
                AppLayout.pagePaddingWide,
                AppSpacing.md,
                AppLayout.pagePaddingWide,
                48,
              ),
              children: [
                if (state.errorMessage case final message?) ...[
                  AppErrorBanner(
                    message: message,
                    onRetry: () => unawaited(cubit.load()),
                    onDismiss: cubit.dismissError,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                ],
                if (state.hasUnread || state.hasMore)
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                      key: const ValueKey<String>(
                        'driver-notifications-read-all',
                      ),
                      onPressed: () => unawaited(cubit.markAllRead()),
                      child: const Text('Mark all read'),
                    ),
                  ),
                if (state.isLoading && state.items.isEmpty)
                  const LinearProgressIndicator(minHeight: 2)
                else if (state.hasLoaded && state.items.isEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.xxxl),
                    child: Text(
                      'No notifications yet.',
                      textAlign: TextAlign.center,
                      style: context.textStyles.bodyMedium?.copyWith(
                        color: context.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                for (final item in state.items)
                  _NotificationRow(
                    notification: item,
                    timeLabel: notificationTimeLabel(item.createdAt, clock),
                    onTap: () => unawaited(cubit.markRead(item.id)),
                  ),
                if (state.hasMore)
                  Padding(
                    padding: const EdgeInsets.only(top: AppSpacing.lg),
                    child: OutlinedButton(
                      key: const ValueKey<String>('driver-notifications-more'),
                      onPressed: state.isLoadingMore
                          ? null
                          : () => unawaited(cubit.loadMore()),
                      child: Text(
                        state.isLoadingMore ? 'Loading' : 'Show older',
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// A short time for a notification: minutes or hours today, otherwise the
/// day and month.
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
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: ExcludeSemantics(
                  child: Container(
                    width: 8,
                    height: 8,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: unread ? colorScheme.primary : Colors.transparent,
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
                        fontWeight: unread ? FontWeight.w600 : FontWeight.w500,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      notification.body,
                      style: textStyles.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    if (timeLabel.isNotEmpty) ...[
                      const SizedBox(height: AppSpacing.xs),
                      Text(
                        timeLabel,
                        style: textStyles.bodySmall?.copyWith(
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
    );
  }
}
