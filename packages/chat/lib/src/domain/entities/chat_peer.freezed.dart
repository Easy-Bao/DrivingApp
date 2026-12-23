// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'chat_peer.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$ChatPeer {
  String get name;
  String get id;
  String get plate;
  String get vehicle;
  String get phone;
  bool get contactAllowed;

  /// Create a copy of ChatPeer
  /// with the given fields replaced by the non-null parameter values.
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  $ChatPeerCopyWith<ChatPeer> get copyWith =>
      _$ChatPeerCopyWithImpl<ChatPeer>(this as ChatPeer, _$identity);

  @override
  bool operator ==(Object other) {
    final _this = this as ChatPeer;
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is ChatPeer &&
            (identical(other.name, _this.name) || other.name == _this.name) &&
            (identical(other.id, _this.id) || other.id == _this.id) &&
            (identical(other.plate, _this.plate) ||
                other.plate == _this.plate) &&
            (identical(other.vehicle, _this.vehicle) ||
                other.vehicle == _this.vehicle) &&
            (identical(other.phone, _this.phone) ||
                other.phone == _this.phone) &&
            (identical(other.contactAllowed, _this.contactAllowed) ||
                other.contactAllowed == _this.contactAllowed));
  }

  @override
  int get hashCode {
    final _this = this as ChatPeer;
    return Object.hash(
      runtimeType,
      _this.name,
      _this.id,
      _this.plate,
      _this.vehicle,
      _this.phone,
      _this.contactAllowed,
    );
  }

  @override
  String toString() {
    final _this = this as ChatPeer;
    return 'ChatPeer(name: ${_this.name}, id: ${_this.id}, plate: ${_this.plate}, vehicle: ${_this.vehicle}, phone: ${_this.phone}, contactAllowed: ${_this.contactAllowed})';
  }
}

/// @nodoc
abstract mixin class $ChatPeerCopyWith<$Res> {
  factory $ChatPeerCopyWith(ChatPeer value, $Res Function(ChatPeer) _then) =
      _$ChatPeerCopyWithImpl;
  @useResult
  $Res call({
    String name,
    String id,
    String plate,
    String vehicle,
    String phone,
    bool contactAllowed,
  });
}

/// @nodoc
class _$ChatPeerCopyWithImpl<$Res> implements $ChatPeerCopyWith<$Res> {
  _$ChatPeerCopyWithImpl(this._self, this._then);

  final ChatPeer _self;
  final $Res Function(ChatPeer) _then;

  /// Create a copy of ChatPeer
  /// with the given fields replaced by the non-null parameter values.
  @pragma('vm:prefer-inline')
  @override
  $Res call({
    Object? name = null,
    Object? id = null,
    Object? plate = null,
    Object? vehicle = null,
    Object? phone = null,
    Object? contactAllowed = null,
  }) {
    return _then(
      ChatPeer(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        plate: null == plate
            ? _self.plate
            : plate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicle: null == vehicle
            ? _self.vehicle
            : vehicle // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        contactAllowed: null == contactAllowed
            ? _self.contactAllowed
            : contactAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}

/// @nodoc

class _ChatPeer extends ChatPeer {
  const _ChatPeer({
    required this.name,
    this.id = '',
    this.plate = '',
    this.vehicle = '',
    this.phone = '',
    this.contactAllowed = false,
  }) : super._();

  @override
  final String name;
  @override
  @JsonKey()
  final String id;
  @override
  @JsonKey()
  final String plate;
  @override
  @JsonKey()
  final String vehicle;
  @override
  @JsonKey()
  final String phone;
  @override
  @JsonKey()
  final bool contactAllowed;

  /// Create a copy of ChatPeer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @JsonKey(includeFromJson: false, includeToJson: false)
  @pragma('vm:prefer-inline')
  _$ChatPeerCopyWith<_ChatPeer> get copyWith =>
      __$ChatPeerCopyWithImpl<_ChatPeer>(this, _$identity);

  @override
  bool operator ==(Object other) {
    return identical(this, other) ||
        (other.runtimeType == runtimeType &&
            other is _ChatPeer &&
            (identical(other.name, name) || other.name == name) &&
            (identical(other.id, id) || other.id == id) &&
            (identical(other.plate, plate) || other.plate == plate) &&
            (identical(other.vehicle, vehicle) || other.vehicle == vehicle) &&
            (identical(other.phone, phone) || other.phone == phone) &&
            (identical(other.contactAllowed, contactAllowed) ||
                other.contactAllowed == contactAllowed));
  }

  @override
  int get hashCode {
    return Object.hash(
      runtimeType,
      name,
      id,
      plate,
      vehicle,
      phone,
      contactAllowed,
    );
  }

  @override
  String toString() {
    return 'ChatPeer(name: $name, id: $id, plate: $plate, vehicle: $vehicle, phone: $phone, contactAllowed: $contactAllowed)';
  }
}

/// @nodoc
abstract mixin class _$ChatPeerCopyWith<$Res>
    implements $ChatPeerCopyWith<$Res> {
  factory _$ChatPeerCopyWith(_ChatPeer value, $Res Function(_ChatPeer) _then) =
      __$ChatPeerCopyWithImpl;
  @override
  @useResult
  $Res call({
    String name,
    String id,
    String plate,
    String vehicle,
    String phone,
    bool contactAllowed,
  });
}

/// @nodoc
class __$ChatPeerCopyWithImpl<$Res> implements _$ChatPeerCopyWith<$Res> {
  __$ChatPeerCopyWithImpl(this._self, this._then);

  final _ChatPeer _self;
  final $Res Function(_ChatPeer) _then;

  /// Create a copy of ChatPeer
  /// with the given fields replaced by the non-null parameter values.
  @override
  @pragma('vm:prefer-inline')
  $Res call({
    Object? name = null,
    Object? id = null,
    Object? plate = null,
    Object? vehicle = null,
    Object? phone = null,
    Object? contactAllowed = null,
  }) {
    return _then(
      _ChatPeer(
        name: null == name
            ? _self.name
            : name // ignore: cast_nullable_to_non_nullable
                  as String,
        id: null == id
            ? _self.id
            : id // ignore: cast_nullable_to_non_nullable
                  as String,
        plate: null == plate
            ? _self.plate
            : plate // ignore: cast_nullable_to_non_nullable
                  as String,
        vehicle: null == vehicle
            ? _self.vehicle
            : vehicle // ignore: cast_nullable_to_non_nullable
                  as String,
        phone: null == phone
            ? _self.phone
            : phone // ignore: cast_nullable_to_non_nullable
                  as String,
        contactAllowed: null == contactAllowed
            ? _self.contactAllowed
            : contactAllowed // ignore: cast_nullable_to_non_nullable
                  as bool,
      ),
    );
  }
}
