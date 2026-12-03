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
  static const _roundRadius = Radius.circular(20);
  static const _joinedRadius = Radius.circular(6);

  final ChatMessage message;
  final bool isOutgoing;
  final bool animate;
  final FutureOr<Uint8List> Function(String messageId) onLoadImage;

  /// Grouped bubbles share a flat edge on the sender side and only the last
  /// one in a group shows its time and delivery state.
  final bool isFirstInGroup;
  final bool isLastInGroup;

  /// Shows a day label above the first message of each day.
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
    final canRetry = isFailed && onRetry != null && !message.hasImage;
    final shape = _shape;

    Widget bubble = message.hasImage
        ? ClipRRect(
            borderRadius: shape,
            child: ChatPicture(
              load: () => onLoadImage(message.id),
              heroTag: 'chat-picture-${message.displayKey}',
              isSending: status == ChatMessageDeliveryStatus.sending,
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
    if (isFailed) bubble = Opacity(opacity: 0.6, child: bubble);
    if (canRetry) {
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
                constraints: BoxConstraints(
                  maxWidth: MediaQuery.sizeOf(context).width * 0.76,
                ),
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
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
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
            const SizedBox(width: 4),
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
    return Padding(
      padding: const EdgeInsets.only(top: 4, left: 4, right: 4),
      child: Semantics(
        liveRegion: true,
        child: canRetry ? GestureDetector(onTap: onRetry, child: label) : label,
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

/// Formats a message time with the device's 12 or 24 hour preference.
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
