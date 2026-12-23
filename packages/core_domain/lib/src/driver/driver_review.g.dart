// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'driver_review.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_DriverReview _$DriverReviewFromJson(Map<String, dynamic> json) =>
    _DriverReview(
      passengerName:
          _readPassengerName(json, 'passengerName') as String? ?? 'Passenger',
      comment: _readComment(json, 'comment') as String? ?? '',
      rating: (_readRating(json, 'rating') as num?)?.toDouble() ?? 0,
      createdAt: _readCreatedAt(json, 'createdAt') == null
          ? null
          : DateTime.parse(_readCreatedAt(json, 'createdAt') as String),
    );
