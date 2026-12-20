// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'chat_message_dto.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_ChatMessageDto _$ChatMessageDtoFromJson(Map<String, dynamic> json) =>
    _ChatMessageDto(
      id: _readId(json, 'id') == null ? '' : _trimmedId(_readId(json, 'id')),
      imageKey: _readImageReference(json, 'imageKey') as String? ?? '',
      text: _text(_readText(json, 'text')),
      senderId: _readSenderId(_readSender(json, 'senderId')),
      createdAt: _createdAt(_readCreatedAt(json, 'createdAt')),
      deliveryStatus: _readDeliveryStatus(json, 'deliveryStatus') == null
          ? ChatMessageDeliveryStatus.sent
          : _deliveryStatus(_readDeliveryStatus(json, 'deliveryStatus')),
      clientMessageId: json['client_message_id'] == null
          ? ''
          : _clientMessageId(json['client_message_id']),
    );
