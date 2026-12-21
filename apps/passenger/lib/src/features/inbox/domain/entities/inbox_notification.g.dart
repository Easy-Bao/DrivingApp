// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'inbox_notification.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_InboxNotification _$InboxNotificationFromJson(Map<String, dynamic> json) =>
    _InboxNotification(
      id: _text(json['id']),
      title: _text(json['title']),
      message: _text(_readMessage(json, 'message')),
      timestamp: _timestamp(_readTimestamp(json, 'timestamp')),
      type: _type(json['type']),
      isRead: _toBool(_readIsRead(json, 'isRead')),
      roomId: _nullableString(_readRoomId(json, 'roomId')),
      peerId: _nullableString(_readPeerId(json, 'peerId')),
      peerName: _nullableString(_readPeerName(json, 'peerName')),
      userId: _nullableString(_readUserId(json, 'userId')),
    );
