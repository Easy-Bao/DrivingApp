import 'dart:async';
import 'dart:typed_data';

import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:design_system/design_system.dart';
import 'package:material_ui/material_ui.dart';

class const ChatMessageBubble({
  super.key,
  required this.message,
  required this.isOutgoing,
  required this.animate,
  required this.onLoadImage,
  this.isFirstInGroup = true,
  this.isLastInGroup = true,
  this.showsDay = false,
  this.onRetry,
}) extends StatelessWidget {
  static const _roundRadius = Radius.circular(AppRadius.xl);
  static const _joinedRadius = Radius.circular(6);

  final ChatMessage message;
  final bool isOutgoing;
  final bool animate;
  final FutureOr<Uint8List> Function(String messageId) onLoadImage;
  final bool isFirstInGroup;
  final bool isLastInGroup;
  final bool showsDay;
  final VoidCallback? onRetry;

  BorderRadius get _shape {
    final senderTop = isFirstInGroup ? _roundRadius : _joinedRadius;
    return BorderRadius.only(
      topLeft: isOutgoing ? _roundRadius : senderTop,
      topRight: isOutgoing ? senderTop : _roundRadius,
      bottomLeft: isOutgoing ? _roundRadius : _joinedRadius,
      bottomRight: isOutgoing ? _joinedRadius : _roundRadius,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final status = message.deliveryStatus;
    final isFailed = isOutgoing && status == ChatMessageDeliveryStatus.failed;
    final canRetry = isFailed && onRetry != null;
    final shape = _shape;

    Widget bubble = message.hasImage
        ? ClipRRect(
            borderRadius: shape,
            child: ChatPicture(
              load: () => onLoadImage(message.id),
              heroTag: 'chat-picture-${message.displayKey}',
              isSending: status == ChatMessageDeliveryStatus.sending,
              borderRadius: shape,
            ),
          )
        : DecoratedBox(
            decoration: BoxDecoration(
              color: isOutgoing
                  ? colors.primary
                  : colors.surfaceContainerHighest,
              borderRadius: shape,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              child: Text(
                message.text,
                style: context.textStyles.bodyLarge?.copyWith(
                  color: isOutgoing ? colors.onPrimary : colors.onSurface,
                  height: 1.3,
                ),
              ),
            ),
          );
    bubble = AnimatedOpacity(
      opacity: isFailed ? 0.6 : 1.0,
      duration: AppMotion.resolveDuration(context, AppMotion.fast),
      curve: AppMotion.easeOut,
      child: bubble,
    );
    // A failed picture still opens on tap, so its label carries the retry.
    if (canRetry && !message.hasImage) {
      bubble = Semantics(
        button: true,
        label: 'Retry sending message',
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onRetry,
          child: bubble,
        ),
      );
    }

    final maxBubbleWidth = (MediaQuery.sizeOf(context).width * 0.76).clamp(
      0.0,
      AppLayout.pageMaxWidth * 0.76,
    );

    return Padding(
      padding: EdgeInsets.only(top: isFirstInGroup ? AppSpacing.md : 2),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (showsDay) _ChatDayLabel(date: message.createdAt),
          AppChatMessageTransition(
            animate: animate,
            isOutgoing: isOutgoing,
            child: Align(
              alignment: isOutgoing
                  ? Alignment.centerRight
                  : Alignment.centerLeft,
              child: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: maxBubbleWidth),
                child: Column(
                  crossAxisAlignment: isOutgoing
                      ? CrossAxisAlignment.end
                      : CrossAxisAlignment.start,
                  children: [
                    bubble,
                    if (isFailed)
                      _FailedLabel(canRetry: canRetry, onRetry: onRetry)
                    else if (isLastInGroup)
                      _MessageMeta(message: message, isOutgoing: isOutgoing),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class const _MessageMeta({required this.message, required this.isOutgoing})
    extends StatelessWidget {
  final ChatMessage message;
  final bool isOutgoing;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final status = message.deliveryStatus;
    final isSeen = status == ChatMessageDeliveryStatus.seen;
    final isDelivered = status == ChatMessageDeliveryStatus.delivered || isSeen;
    return Padding(
      padding: const EdgeInsets.only(
        top: AppSpacing.xs,
        left: AppSpacing.xs,
        right: AppSpacing.xs,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            formatChatTime(context, message.createdAt),
            style: context.textStyles.labelSmall?.tabular.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
          if (isOutgoing) ...[
            const SizedBox(width: AppSpacing.xs),
            AppChatDeliveryIndicator(
              isSending: status == ChatMessageDeliveryStatus.sending,
              isDelivered: isDelivered,
              isSeen: isSeen,
              isFailed: false,
              color: isSeen ? colors.primary : colors.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );
  }
}

class const _FailedLabel({required this.canRetry, this.onRetry})
    extends StatelessWidget {
  final bool canRetry;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final label = Text(
      canRetry ? 'Not sent. Tap to retry.' : 'Not sent',
      style: context.textStyles.labelSmall?.copyWith(
        color: canRetry ? colors.error : colors.onSurfaceVariant,
        fontWeight: FontWeight.w500,
      ),
    );
    if (!canRetry) {
      return Padding(
        padding: const EdgeInsets.only(
          top: AppSpacing.xs,
          left: AppSpacing.xs,
          right: AppSpacing.xs,
        ),
        child: Semantics(liveRegion: true, child: label),
      );
    }
    return Semantics(
      button: true,
      liveRegion: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onRetry,
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppSize.minimumTouchTarget,
            minWidth: AppSize.minimumTouchTarget,
          ),
          child: Align(
            alignment: Alignment.centerRight,
            widthFactor: 1,
            heightFactor: 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs,
                vertical: AppSpacing.sm,
              ),
              child: label,
            ),
          ),
        ),
      ),
    );
  }
}

class const _ChatDayLabel({required this.date}) extends StatelessWidget {
  final DateTime date;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Center(
        child: Text(
          formatChatDay(context, date),
          style: context.textStyles.labelSmall?.copyWith(
            color: colors.onSurfaceVariant,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

String formatChatTime(BuildContext context, DateTime dateTime) {
  return MaterialLocalizations.of(context).formatTimeOfDay(
    TimeOfDay.fromDateTime(dateTime.toLocal()),
    alwaysUse24HourFormat: MediaQuery.alwaysUse24HourFormatOf(context),
  );
}

String formatChatDay(BuildContext context, DateTime dateTime, {DateTime? now}) {
  final local = dateTime.toLocal();
  final today = DateUtils.dateOnly(now ?? DateTime.now());
  final day = DateUtils.dateOnly(local);
  final difference = today.difference(day).inDays;
  if (difference == 0) return 'Today';
  if (difference == 1) return 'Yesterday';
  return MaterialLocalizations.of(context).formatMediumDate(local);
}
