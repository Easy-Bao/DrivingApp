import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_unread_summary.freezed.dart';

/// Unread messages from the other participant, counted on the server.
@freezed
abstract class ChatUnreadSummary with _$ChatUnreadSummary {
  const factory ChatUnreadSummary({
    required int count,

    /// When the other participant last wrote, in UTC, if they have written.
    DateTime? latestPeerMessageAt,
  }) = _ChatUnreadSummary;
}
