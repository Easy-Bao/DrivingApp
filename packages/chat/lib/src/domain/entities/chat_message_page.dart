import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_message_page.freezed.dart';

/// One page of room history, oldest first.
@freezed
abstract class ChatMessagePage with _$ChatMessagePage {
  const factory ChatMessagePage({
    required List<ChatMessage> messages,

    /// Whether the server holds messages older than this page.
    @Default(false) bool hasMore,
  }) = _ChatMessagePage;

  static const defaultSize = 50;
}
