import 'package:freezed_annotation/freezed_annotation.dart';

part 'chat_peer.freezed.dart';

@freezed
abstract class ChatPeer with _$ChatPeer {
  const factory ChatPeer({
    required String name,
    @Default('') String id,
    @Default('') String plate,
    @Default('') String vehicle,
    @Default('') String phone,
    @Default(false) bool contactAllowed,
  }) = _ChatPeer;

  const ChatPeer._();

  bool get canCall => contactAllowed && phone.trim().isNotEmpty;

  String get vehicleLabel =>
      [plate, vehicle].where((value) => value.isNotEmpty).join(' · ');
}
