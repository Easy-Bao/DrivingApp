import 'package:chat/src/domain/entities/chat_message.dart';

/// Messages from one sender sent close together read as one block.
const chatMessageGroupWindow = Duration(minutes: 2);

/// Whether [newer] continues the block that [older] belongs to.
bool continuesChatGroup(ChatMessage older, ChatMessage newer) {
  if (older.senderId != newer.senderId) return false;
  if (!isSameChatDay(older.createdAt, newer.createdAt)) return false;
  final gap = newer.createdAt.difference(older.createdAt).abs();
  return gap <= chatMessageGroupWindow;
}

bool isSameChatDay(DateTime left, DateTime right) {
  final a = left.toLocal();
  final b = right.toLocal();
  return a.year == b.year && a.month == b.month && a.day == b.day;
}
