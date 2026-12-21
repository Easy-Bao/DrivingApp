import 'package:foundation/foundation.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

part 'inbox_notification.freezed.dart';
part 'inbox_notification.g.dart';

@freezed
abstract class InboxNotification with _$InboxNotification {
  const factory InboxNotification({
    @JsonKey(fromJson: _text) required String id,
    @JsonKey(fromJson: _text) required String title,
    @JsonKey(readValue: _readMessage, fromJson: _text) required String message,
    @JsonKey(readValue: _readTimestamp, fromJson: _timestamp)
    required DateTime timestamp,
    @JsonKey(fromJson: _type) required String type,
    @JsonKey(readValue: _readIsRead, fromJson: _toBool) required bool isRead,
    @JsonKey(readValue: _readRoomId, fromJson: _nullableString) String? roomId,
    @JsonKey(readValue: _readPeerId, fromJson: _nullableString) String? peerId,
    @JsonKey(readValue: _readPeerName, fromJson: _nullableString)
    String? peerName,
    @JsonKey(readValue: _readUserId, fromJson: _nullableString) String? userId,
  }) = _InboxNotification;

  factory InboxNotification.fromJson(Map<String, dynamic> json) =>
      _$InboxNotificationFromJson(json);
}

Object? _readMessage(Map<dynamic, dynamic> json, String _) =>
    json['message'] ?? json['body'];

Object? _readTimestamp(Map<dynamic, dynamic> json, String _) =>
    json['timestamp'] ?? json['created_at'];

Object? _readIsRead(Map<dynamic, dynamic> json, String _) =>
    json['isRead'] ?? json['is_read'];

Object? _readRoomId(Map<dynamic, dynamic> json, String _) =>
    json['roomId'] ?? json['room_id'];

Object? _readPeerId(Map<dynamic, dynamic> json, String _) =>
    json['peerId'] ?? json['peer_id'];

Object? _readPeerName(Map<dynamic, dynamic> json, String _) =>
    json['peerName'] ?? json['peer_name'];

Object? _readUserId(Map<dynamic, dynamic> json, String _) =>
    json['userId'] ?? json['user_id'];

String _text(Object? value) => SafeParse.toStringValue(value);

String _type(Object? value) => SafeParse.toStringValue(value, 'system');

DateTime _timestamp(Object? value) =>
    DateTime.tryParse(_text(value)) ?? DateTime.now();

String? _nullableString(Object? value) {
  final normalized = _text(value).trim();
  return normalized.isEmpty ? null : normalized;
}

bool _toBool(Object? value) {
  if (value is bool) return value;
  return value?.toString().toLowerCase() == 'true';
}
