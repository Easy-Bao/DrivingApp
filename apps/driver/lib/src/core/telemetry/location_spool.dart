import 'dart:convert';

import 'package:foundation/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

final class LocationPoint {
  const LocationPoint({
    required this.latitude,
    required this.longitude,
    required this.observedAt,
    this.heading,
    this.speed,
  });

  final double latitude;
  final double longitude;
  final DateTime observedAt;
  final double? heading;
  final double? speed;

  Map<String, Object?> toJson() => {
    'latitude': latitude,
    'longitude': longitude,
    'observed_at': observedAt.toUtc().toIso8601String(),
    'heading': heading,
    'speed': speed,
  };

  factory LocationPoint.fromJson(Map<String, dynamic> json) {
    return LocationPoint(
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      observedAt: DateTime.parse(json['observed_at'] as String).toUtc(),
      heading: (json['heading'] as num?)?.toDouble(),
      speed: (json['speed'] as num?)?.toDouble(),
    );
  }
}

enum LocationSendOutcome { sent, drop, retry }

typedef LocationSender = Future<bool> Function(LocationPoint point);
typedef LocationOutcomeSender = Future<LocationSendOutcome> Function(
  LocationPoint point,
);

/// Persists location points until the server accepts them.
///
/// The server keeps only each driver's latest position and ignores points
/// older than about a minute, so the queue holds only the last minute of
/// points, at most [_maximumPoints]. A long offline stretch therefore ends
/// with a handful of requests instead of one per point recorded.
///
/// The app and its background service run in separate isolates, and the
/// in-memory operation queue below only orders calls inside one isolate. Each
/// isolate therefore keeps its own stored list, so neither can overwrite
/// points the other just queued or flushed.
final class LocationSpool {
  static const foregroundStorageKey = 'driver_location_spool_v1';
  static const backgroundStorageKey = 'driver_location_spool_background_v1';
  static const _allStorageKeys = [foregroundStorageKey, backgroundStorageKey];
  static const _maximumPoints = 20;
  static const maximumPointSpan = Duration(seconds: 60);
  static const _flushCommitBatchSize = 10;

  LocationSpool({
    SharedPreferencesAsync? preferences,
    this._storageKey = foregroundStorageKey,
  }) : _preferences = preferences ?? SharedPreferencesAsync();

  final SharedPreferencesAsync _preferences;
  final String _storageKey;
  Future<void> _operation = Future<void>.value();

  Future<void> enqueue(LocationPoint point) {
    return _serialize(
      () => traceTimelineStage('driver.location_spool.enqueue', () async {
        final points = await _read()
          ..add(point);
        _dropSupersededPoints(points);
        await _write(points);
      }),
    );
  }

  /// Removes queued points from every isolate. Sign-out calls this after
  /// background telemetry has stopped, so no other isolate is writing.
  Future<void> clear() {
    return _serialize(() async {
      for (final key in _allStorageKeys) {
        await _preferences.remove(key);
      }
    });
  }

  Future<bool> flush(LocationSender send) {
    return flushWithOutcome((point) async {
      return await send(point)
          ? LocationSendOutcome.sent
          : LocationSendOutcome.retry;
    });
  }

  Future<bool> flushWithOutcome(LocationOutcomeSender send) {
    return _serialize(
      () => traceTimelineStage('driver.location_spool.flush', () async {
        final points = await _read();
        if (_dropSupersededPoints(points)) await _write(points);
        while (points.isNotEmpty) {
          var consumedCount = 0;
          while (consumedCount < _flushCommitBatchSize &&
              consumedCount < points.length) {
            final LocationSendOutcome outcome;
            try {
              outcome = await send(points[consumedCount]);
            } catch (_) {
              // Keep the acknowledged part of this batch from being replayed.
              if (consumedCount > 0) {
                points.removeRange(0, consumedCount);
                await _write(points);
              }
              rethrow;
            }
            if (outcome == LocationSendOutcome.retry) {
              if (consumedCount > 0) {
                points.removeRange(0, consumedCount);
                await _write(points);
              }
              return false;
            }
            consumedCount++;
          }

          // A process restart may replay one acknowledged batch; the server
          // treats already-seen timestamps as successful stale-point no-ops.
          points.removeRange(0, consumedCount);
          await _write(points);
        }
        return true;
      }),
    );
  }

  /// Keeps points within [maximumPointSpan] of the newest one, up to
  /// [_maximumPoints]. Ages are compared between points, not to the clock, so
  /// a queue restored after a long pause still delivers its latest point.
  /// Returns whether anything was removed.
  static bool _dropSupersededPoints(List<LocationPoint> points) {
    if (points.isEmpty) return false;
    final before = points.length;
    var newest = points.first.observedAt;
    for (final point in points) {
      if (point.observedAt.isAfter(newest)) newest = point.observedAt;
    }
    final oldestKept = newest.subtract(maximumPointSpan);
    points.removeWhere((point) => point.observedAt.isBefore(oldestKept));
    if (points.length > _maximumPoints) {
      points.removeRange(0, points.length - _maximumPoints);
    }
    return points.length != before;
  }

  Future<List<LocationPoint>> _read() async {
    final encoded = await _preferences.getString(_storageKey);
    if (encoded == null || encoded.isEmpty) return <LocationPoint>[];
    try {
      final decoded = jsonDecode(encoded);
      if (decoded is! List) {
        await _preferences.remove(_storageKey);
        return <LocationPoint>[];
      }
      final validPoints = <LocationPoint>[];
      var skippedCorruptEntry = false;
      for (final item in decoded) {
        if (item is! Map) {
          skippedCorruptEntry = true;
          continue;
        }
        try {
          validPoints.add(
            LocationPoint.fromJson(Map<String, dynamic>.from(item)),
          );
        } on FormatException {
          skippedCorruptEntry = true;
        } on TypeError {
          skippedCorruptEntry = true;
        }
      }
      if (skippedCorruptEntry) {
        await _write(validPoints);
      }
      return validPoints;
    } on FormatException {
      await _preferences.remove(_storageKey);
      return <LocationPoint>[];
    } on TypeError {
      await _preferences.remove(_storageKey);
      return <LocationPoint>[];
    }
  }

  Future<void> _write(List<LocationPoint> points) async {
    if (points.isEmpty) {
      await _preferences.remove(_storageKey);
      return;
    }
    await _preferences.setString(
      _storageKey,
      jsonEncode(points.map((point) => point.toJson()).toList()),
    );
  }

  Future<T> _serialize<T>(Future<T> Function() action) {
    final next = _operation.then((_) => action());
    _operation = next.then<void>((_) {}, onError: (_, _) {});
    return next;
  }
}
