import 'package:chat/src/domain/entities/chat_message.dart';
import 'package:equatable/equatable.dart';

/// One page of room history, oldest first.
class const ChatMessagePage({required this.messages, this.hasMore = false})
    extends Equatable {
  static const defaultSize = 50;

  final List<ChatMessage> messages;

  /// Whether the server holds messages older than this page.
  final bool hasMore;

  @override
  List<Object?> get props => [messages, hasMore];
}
