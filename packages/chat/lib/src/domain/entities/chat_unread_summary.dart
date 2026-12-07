import 'package:equatable/equatable.dart';

/// Unread messages from the other participant, counted on the server.
class const ChatUnreadSummary({required this.count, this.latestPeerMessageAt})
    extends Equatable {
  final int count;

  /// When the other participant last wrote, in UTC, if they have written.
  final DateTime? latestPeerMessageAt;

  @override
  List<Object?> get props => [count, latestPeerMessageAt];
}
