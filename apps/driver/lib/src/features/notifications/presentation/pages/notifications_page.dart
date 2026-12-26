import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/credits/credits_routes.dart';
import 'package:driver/src/features/notifications/domain/entities/driver_notification.dart';
import 'package:driver/src/features/notifications/domain/entities/lost_item_request.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_cubit.dart';
import 'package:driver/src/features/notifications/presentation/bloc/notifications_state.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';
import 'package:vector_graphics/vector_graphics_compat.dart';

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
          final hasLoadError =
              state.errorMessage != null &&
              state.items.isEmpty &&
              state.lostItems.isEmpty;
          return LayoutBuilder(
            builder: (context, constraints) {
              final horizontalPadding = constraints.maxWidth < 360
                  ? AppLayout.pagePadding
                  : AppLayout.pagePaddingWide;
              return AppRefreshIndicator(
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
                      child: state.errorMessage != null && !hasLoadError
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
                    if (state.lostItems.isNotEmpty) ...[
                      const Padding(
                        padding: EdgeInsets.only(
                          top: AppSpacing.lg,
                          bottom: AppSpacing.md,
                        ),
                        child: AppSectionHeader('Lost items'),
                      ),
                      for (final request in state.lostItems)
                        Padding(
                          padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                          child: _LostItemCard(
                            request: request,
                            timeLabel: notificationTimeLabel(
                              request.createdAt,
                              clock,
                            ),
                            onAnswer: (found) => unawaited(
                              showLostItemAnswerSheet(
                                context,
                                found: found,
                                onSubmit: (note) => cubit.answerLostItem(
                                  request.id,
                                  found: found,
                                  note: note,
                                ),
                              ),
                            ),
                          ),
                        ),
                      const SizedBox(height: AppSpacing.md),
                    ],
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
                    else if (state.errorMessage case final message?
                        when hasLoadError)
                      AppEmptyView(
                        illustration: AppIllustration.offline,
                        title: AppNetworkStatusScope.isUnavailableOf(context)
                            ? 'No internet connection'
                            : 'Unable to load notifications',
                        message: message,
                        actionLabel: 'Retry',
                        onAction: () => unawaited(cubit.load()),
                      )
                    else if (state.hasLoaded &&
                        state.items.isEmpty &&
                        state.lostItems.isEmpty)
                      const AppEmptyView(
                        illustration: AppIllustration.notifications,
                        title: 'No notifications yet',
                        message: 'Document reviews and account updates will show up here.',
                      ),
                    for (final group in groupNotificationsByDay(
                      state.items,
                      clock,
                    )) ...[
                      Padding(
                        padding: const EdgeInsets.only(
                          top: AppSpacing.lg,
                          bottom: AppSpacing.md,
                        ),
                        child: AppSectionHeader(group.label),
                      ),
                      for (final (index, notification)
                          in group.items.indexed) ...[
                        if (index > 0) const Divider(height: 1, indent: 60),
                        _NotificationRow(
                          notification: notification,
                          timeLabel: notificationTimeLabel(
                            notification.createdAt,
                            clock,
                          ),
                          hasDestination:
                              _destinationPath(notification.type) != null,
                          onTap: () => _handleTap(context, cubit, notification),
                        ),
                      ],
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
    final isAnnouncement = notification.type == 'announcement';
    final customAsset = _notificationSvgAsset(notification);
    final isHighlighted = unread && !isAnnouncement && customAsset == null;
    return Semantics(
      button: interactive,
      label: unread ? 'Unread' : null,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: interactive ? onTap : null,
          enableFeedback: false,
          splashFactory: NoSplash.splashFactory,
          overlayColor: AppQuietInteraction.focusOverlay(colorScheme.primary),
          borderRadius: BorderRadius.circular(AppRadius.md),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                AppIconTile(
                  _notificationIcon(notification.type),
                  color: isHighlighted ? colorScheme.onPrimary : null,
                  backgroundColor: isHighlighted ? colorScheme.primary : null,
                  picture: isAnnouncement
                      ? const AppIllustrationPicture(
                          AppIllustration.announcement,
                          height: 36,
                        )
                      : customAsset == null
                      ? null
                      : _NotificationSvgIcon(customAsset),
                ),
                const SizedBox(width: AppSpacing.lg),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        notification.title,
                        style: textStyles.bodyLarge?.copyWith(
                          fontWeight: unread
                              ? AppFontWeight.strong
                              : AppFontWeight.regular,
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

IconData _notificationIcon(String type) => switch (type) {
  'credit_top_up' => AppIcons.wallet,
  'document' => AppIcons.fileText,
  'chat' || 'message' || 'passenger_message' => AppIcons.messageCircle,
  _ => AppIcons.bell,
};

String? _notificationSvgAsset(DriverNotification notification) {
  final title = notification.title.trim().toLowerCase();
  return switch (notification.type) {
    'document' when title.contains('approved') && !title.contains('not') =>
      'assets/notifications/document-approved-icon.svg',
    'document'
        when title.contains('reject') ||
            title.contains('not approved') ||
            title.contains('attention') =>
      'assets/notifications/document-rejected-icon.svg',
    'credit_top_up' when title.contains('approved') && !title.contains('not') =>
      'assets/credits/credits-topup-icon.svg',
    'chat' ||
    'message' ||
    'passenger_message' => 'assets/notifications/passenger-message-icon.svg',
    _ => null,
  };
}

class const _NotificationSvgIcon(this.asset) extends StatelessWidget {
  static const _iconSize = 30.0;

  final String asset;

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SvgPicture(
        _CachedNotificationSvgLoader(asset),
        width: _iconSize,
        height: _iconSize,
        fit: BoxFit.contain,
        excludeFromSemantics: true,
        renderingStrategy: RenderingStrategy.raster,
      ),
    );
  }
}

class const _CachedNotificationSvgLoader(super.asset) extends AssetBytesLoader {
  @override
  Future<ByteData> loadBytes(BuildContext? context) =>
      svg.cache.putIfAbsent(cacheKey(context), () => super.loadBytes(context));
}

class const _NotificationsLoadingSkeleton() extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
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
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Bone.square(
                      size: 44,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.md),
                      ),
                    ),
                    SizedBox(width: AppSpacing.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Bone.text(width: 150, fontSize: 16),
                          SizedBox(height: AppSpacing.xs),
                          Bone.multiText(lines: 2, fontSize: 14),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class const _LostItemCard({
  required this.request,
  required this.timeLabel,
  required this.onAnswer,
}) extends StatelessWidget {
  final LostItemRequest request;
  final String timeLabel;
  final ValueChanged<bool> onAnswer;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final route = [
      request.pickupName,
      request.dropoffName,
    ].where((part) => part.isNotEmpty).join(' to ');
    return Container(
      key: ValueKey<String>('driver-lost-item-${request.id}'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colorScheme.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  request.description,
                  style: textStyles.titleMedium?.copyWith(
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
            ],
          ),
          if (route.isNotEmpty) ...[
            const SizedBox(height: AppSpacing.xs),
            Text(
              route,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: textStyles.bodyMedium?.copyWith(
                color: colorScheme.onSurfaceVariant,
              ),
            ),
          ],
          const SizedBox(height: AppSpacing.md),
          Text(
            'Check your vehicle, then let the passenger know.',
            style: textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: ValueKey<String>('driver-lost-item-${request.id}-none'),
                  style: AppQuietInteraction.outlinedButtonStyle(context)
                      .copyWith(
                        backgroundColor: WidgetStatePropertyAll(
                          colorScheme.surfaceContainerLowest,
                        ),
                        side: const WidgetStatePropertyAll(BorderSide.none),
                      ),
                  onPressed: () => onAnswer(false),
                  child: const Text('Not found'),
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: FilledButton(
                  key: ValueKey<String>('driver-lost-item-${request.id}-found'),
                  style: AppQuietInteraction.filledButtonStyle(context),
                  onPressed: () => onAnswer(true),
                  child: const Text('Found it'),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

Future<void> showLostItemAnswerSheet(
  BuildContext context, {
  required bool found,
  required Future<String?> Function(String note) onSubmit,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    useSafeArea: true,
    backgroundColor: context.colorScheme.surfaceContainerLowest,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(AppRadius.sheet),
      ),
    ),
    builder: (_) => _LostItemAnswerForm(found: found, onSubmit: onSubmit),
  );
}

class _LostItemAnswerForm extends StatefulWidget {
  const _LostItemAnswerForm({required this.found, required this.onSubmit});

  final bool found;
  final Future<String?> Function(String note) onSubmit;

  @override
  State<_LostItemAnswerForm> createState() => _LostItemAnswerFormState();
}

class _LostItemAnswerFormState extends State<_LostItemAnswerForm> {
  final _noteController = TextEditingController();
  bool _isSending = false;
  String? _errorMessage;

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    if (_isSending) return;
    setState(() {
      _isSending = true;
      _errorMessage = null;
    });
    final error = await widget.onSubmit(_noteController.text.trim());
    if (!mounted) return;
    if (error == null) {
      Navigator.of(context).pop();
      return;
    }
    setState(() {
      _isSending = false;
      _errorMessage = error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(
            AppSpacing.xxl,
            AppSpacing.xs,
            AppSpacing.xxl,
            AppSpacing.lg,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Semantics(
                header: true,
                child: Text(
                  widget.found ? 'You found the item' : 'Item not found',
                  style: textStyles.headlineSmall,
                ),
              ),
              const SizedBox(height: AppSpacing.sm),
              Text(
                widget.found
                    ? 'The passenger gets a notice in their inbox. Add how they can get it back.'
                    : 'The passenger gets a notice that the item was not in your vehicle.',
                style: textStyles.bodyMedium?.copyWith(
                  color: colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.lg),
              TextField(
                key: const ValueKey<String>('driver-lost-item-note'),
                controller: _noteController,
                minLines: 2,
                maxLines: 4,
                maxLength: 300,
                enabled: !_isSending,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: 'Note (optional)',
                  hintText: widget.found
                      ? 'Message me to arrange pickup'
                      : 'Checked the seats and trunk',
                  alignLabelWithHint: true,
                ),
              ),
              if (_errorMessage case final error?) ...[
                const SizedBox(height: AppSpacing.sm),
                Semantics(
                  liveRegion: true,
                  child: Text(
                    error,
                    style: textStyles.bodyMedium?.copyWith(
                      color: colorScheme.error,
                    ),
                  ),
                ),
              ],
              const SizedBox(height: AppSpacing.lg),
              FilledButton(
                key: const ValueKey<String>('driver-lost-item-send'),
                style: AppQuietInteraction.filledButtonStyle(context),
                onPressed: _isSending ? null : _send,
                child: Text(_isSending ? 'Sending…' : 'Send to passenger'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
