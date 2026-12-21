import 'dart:math' as math;

import 'package:freezed_annotation/freezed_annotation.dart';

part 'demand_heatmap_viewport.freezed.dart';

typedef DemandHeatmapTileLoader<T> = Future<List<T>> Function(
  MapViewportBounds bounds,
);

class const MapViewportBounds({
  required this.minLatitude,
  required this.minLongitude,
  required this.maxLatitude,
  required this.maxLongitude,
}) {
  final double minLatitude;
  final double minLongitude;
  final double maxLatitude;
  final double maxLongitude;

  bool get isValid =>
      minLatitude.isFinite &&
      minLongitude.isFinite &&
      maxLatitude.isFinite &&
      maxLongitude.isFinite &&
      minLatitude >= -90 &&
      maxLatitude <= 90 &&
      minLatitude <= maxLatitude &&
      minLongitude >= -180 &&
      maxLongitude <= 180 &&
      minLongitude <= maxLongitude;
}

final class DemandHeatmapViewportCoordinator<T> {
  DemandHeatmapViewportCoordinator({
    required this.loadTile,
    this.tileSizeDegrees = 0.05,
    this.maxLoadedTiles = defaultMaxLoadedTiles,
    this.maxTilesPerRefresh = defaultMaxTilesPerRefresh,
    this.maxConcurrentLoads = defaultMaxConcurrentLoads,
    this.tileTtl = defaultTileTtl,
    this.clock = DateTime.now,
  }) : assert(tileSizeDegrees > 0),
       assert(maxLoadedTiles > 0),
       assert(maxTilesPerRefresh > 0),
       assert(maxConcurrentLoads > 0);

  static const int defaultMaxLoadedTiles = 128;
  static const int defaultMaxTilesPerRefresh = 64;
  static const int defaultMaxConcurrentLoads = 4;
  static const Duration defaultTileTtl = Duration(seconds: 90);

  final DemandHeatmapTileLoader<T> loadTile;
  final double tileSizeDegrees;
  final int maxLoadedTiles;
  final int maxTilesPerRefresh;
  final int maxConcurrentLoads;

  /// How long a loaded tile is shown before it is fetched again, since
  /// demand changes through a shift.
  final Duration tileTtl;
  final DateTime Function() clock;
  final Map<_HeatmapTile, _LoadedTile<T>> _loadedTiles = {};
  final Map<_HeatmapTile, Future<List<T>>> _inFlightTiles = {};
  int _generation = 0;

  /// Loads the tiles covering [viewport] and returns their items.
  ///
  /// Tiles load a few at a time. A tile that fails is left out and tried
  /// again on the next refresh; the refresh throws only when every tile it
  /// needed failed and there is nothing to show.
  Future<List<T>> refresh(MapViewportBounds viewport) async {
    if (!viewport.isValid) {
      throw ArgumentError.value(viewport, 'viewport', 'bounds are invalid');
    }

    final visibleTiles = _tilesFor(viewport);
    for (final tile in visibleTiles) {
      _touchTile(tile);
    }
    final pending = [
      for (final tile in visibleTiles)
        if (!_isFresh(tile)) tile,
    ];
    Object? firstError;
    StackTrace? firstStackTrace;
    var failures = 0;
    var next = 0;
    Future<void> worker() async {
      while (next < pending.length) {
        final tile = pending[next++];
        try {
          await _load(tile);
        } catch (error, stackTrace) {
          failures++;
          firstError ??= error;
          firstStackTrace ??= stackTrace;
        }
      }
    }

    await Future.wait([
      for (var i = 0; i < math.min(maxConcurrentLoads, pending.length); i++)
        worker(),
    ]);
    final items = [
      for (final tile in visibleTiles) ...?_loadedTiles[tile]?.items,
    ];
    final error = firstError;
    if (error != null && failures == pending.length && items.isEmpty) {
      Error.throwWithStackTrace(error, firstStackTrace!);
    }
    return items;
  }

  void clear() {
    _generation++;
    _loadedTiles.clear();
    _inFlightTiles.clear();
  }

  bool _isFresh(_HeatmapTile tile) {
    final loaded = _loadedTiles[tile];
    return loaded != null && clock().difference(loaded.loadedAt) < tileTtl;
  }

  Future<void> _load(_HeatmapTile tile) async {
    final existingRequest = _inFlightTiles[tile];
    if (existingRequest != null) {
      await existingRequest;
      return;
    }

    final requestGeneration = _generation;
    final request = loadTile(tile.bounds(tileSizeDegrees));
    _inFlightTiles[tile] = request;
    try {
      final items = List<T>.unmodifiable(await request);
      if (requestGeneration == _generation) {
        _insertLoadedTile(tile, items);
      }
    } catch (_) {
      // Expired data is not shown in place of a tile that cannot reload.
      if (requestGeneration == _generation) _loadedTiles.remove(tile);
      rethrow;
    } finally {
      if (identical(_inFlightTiles[tile], request)) {
        final _ = _inFlightTiles.remove(tile);
      }
    }
  }

  void _touchTile(_HeatmapTile tile) {
    final existing = _loadedTiles.remove(tile);
    if (existing != null) {
      _loadedTiles[tile] = existing;
    }
  }

  void _insertLoadedTile(_HeatmapTile tile, List<T> items) {
    _loadedTiles.remove(tile);
    _loadedTiles[tile] = _LoadedTile(items, clock());
    while (_loadedTiles.length > maxLoadedTiles) {
      _loadedTiles.remove(_loadedTiles.keys.first);
    }
  }

  List<_HeatmapTile> _tilesFor(MapViewportBounds viewport) {
    var minLatitudeTile = _tileIndex(viewport.minLatitude);
    var maxLatitudeTile = _tileIndex(viewport.maxLatitude);
    var minLongitudeTile = _tileIndex(viewport.minLongitude);
    var maxLongitudeTile = _tileIndex(viewport.maxLongitude);

    final latSpan = maxLatitudeTile - minLatitudeTile + 1;
    final lngSpan = maxLongitudeTile - minLongitudeTile + 1;
    if (latSpan * lngSpan > maxTilesPerRefresh) {
      final sideLimit = math.max(1, math.sqrt(maxTilesPerRefresh).floor());
      final centerLat = (minLatitudeTile + maxLatitudeTile) ~/ 2;
      final centerLng = (minLongitudeTile + maxLongitudeTile) ~/ 2;
      final halfLat = sideLimit ~/ 2;
      final halfLng = (maxTilesPerRefresh ~/ sideLimit) ~/ 2;
      minLatitudeTile = math.max(minLatitudeTile, centerLat - halfLat);
      maxLatitudeTile = math.min(
        maxLatitudeTile,
        minLatitudeTile + sideLimit - 1,
      );
      final maxLngCount = math.max(
        1,
        maxTilesPerRefresh ~/ (maxLatitudeTile - minLatitudeTile + 1),
      );
      minLongitudeTile = math.max(minLongitudeTile, centerLng - halfLng);
      maxLongitudeTile = math.min(
        maxLongitudeTile,
        minLongitudeTile + maxLngCount - 1,
      );
    }

    final tiles = <_HeatmapTile>[];
    for (
      var latitude = minLatitudeTile;
      latitude <= maxLatitudeTile && tiles.length < maxTilesPerRefresh;
      latitude++
    ) {
      for (
        var longitude = minLongitudeTile;
        longitude <= maxLongitudeTile && tiles.length < maxTilesPerRefresh;
        longitude++
      ) {
        tiles.add(_HeatmapTile(latitude, longitude));
      }
    }
    return tiles;
  }

  int _tileIndex(double coordinate) => (coordinate / tileSizeDegrees).floor();
}

class const _LoadedTile<T>(this.items, this.loadedAt) {
  final List<T> items;
  final DateTime loadedAt;
}

@freezed
abstract class _HeatmapTile with _$HeatmapTile {
  const factory _HeatmapTile(int latitudeIndex, int longitudeIndex) =
      __HeatmapTile;

  const _HeatmapTile._();

  MapViewportBounds bounds(double tileSizeDegrees) {
    final minLatitude = _clampLatitude(latitudeIndex * tileSizeDegrees);
    final minLongitude = _clampLongitude(longitudeIndex * tileSizeDegrees);
    return MapViewportBounds(
      minLatitude: minLatitude,
      minLongitude: minLongitude,
      maxLatitude: _clampLatitude((latitudeIndex + 1) * tileSizeDegrees),
      maxLongitude: _clampLongitude((longitudeIndex + 1) * tileSizeDegrees),
    );
  }

  double _clampLatitude(double value) => value.clamp(-90.0, 90.0).toDouble();

  double _clampLongitude(double value) => value.clamp(-180.0, 180.0).toDouble();
}
