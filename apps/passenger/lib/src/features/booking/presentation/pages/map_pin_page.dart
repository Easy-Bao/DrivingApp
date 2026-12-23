import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter/services.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/booking/presentation/formatters/map_pin_address_formatter.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_bottom_sheet.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_map.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_pin_search_bar.dart';
import 'package:passenger/src/features/booking/presentation/widgets/map_selection_marker.dart';

enum MapPinFlow { pickup, destination, savedPlace }

extension MapPinFlowCopy on MapPinFlow {
  String get locationLabel => switch (this) {
    MapPinFlow.pickup => 'Pickup',
    MapPinFlow.destination => 'Destination',
    MapPinFlow.savedPlace => 'Saved place',
  };

  String get confirmationLabel => switch (this) {
    MapPinFlow.pickup => 'Confirm pickup',
    MapPinFlow.destination => 'Confirm destination',
    MapPinFlow.savedPlace => 'Use this location',
  };
}

const _placeholderAddress = 'Move the map to choose a location';
const _resolvingAddress = 'Finding address…';

class const MapPinPage({
  super.key,
  this.flow = MapPinFlow.pickup,
  this.mapRetention,
  this.initialLatitude,
  this.initialLongitude,
  this.searchPlaces,
  this.placeFromCoordinates,
  this.mapBuilder,
}) extends StatefulWidget {
  final MapPinFlow flow;
  final MapPinMapRetention? mapRetention;
  final double? initialLatitude;
  final double? initialLongitude;

  final Future<Result<List<Place>, PlaceFailure>> Function(
    String query, {
    double? latitude,
    double? longitude,
  })?
  searchPlaces;

  final Future<Place?> Function(double latitude, double longitude)?
  placeFromCoordinates;

  final Widget Function(BuildContext context, MapPinMapConfig config)?
  mapBuilder;

  @override
  State<MapPinPage> createState() => _MapPinPageState();
}

class _MapPinPageState()
    extends State<MapPinPage>
    with SingleTickerProviderStateMixin {
  AppMapController? _mapController;
  String _address = _placeholderAddress;
  String _subAddress = '';
  bool _isGeocoding = false;
  bool _isLocatingCurrent = false;
  bool _isOpeningDestinationSearch = false;
  int _poiSelectionId = 0;
  bool _isPopping = false;
  bool _hasUserPannedMap = false;
  bool _isProgrammaticCameraMove = false;
  int _geocodeRequestId = 0;
  (double, double)? _geocodedPoint;
  bool _geocodeFailed = false;
  bool _locationUnavailable = false;
  Timer? _idleGeocodeTimer;
  final TextEditingController _searchController = TextEditingController();
  final FocusNode _searchFocusNode = FocusNode();
  Timer? _searchTimer;
  int _searchRequestId = 0;
  bool _isSearching = false;
  bool _showSearchResults = false;
  List<Place> _searchResults = const <Place>[];
  String? _searchError;

  static const _searchDelay = Duration(milliseconds: 300);

  static const _idleGeocodeDelay = Duration(milliseconds: 200);
  late final AnimationController _pinAnimationController;
  late final CurvedAnimation _pinLiftAnimation;
  double? _centerLat;
  double? _centerLng;
  MapPinMapConfig? _mapConfig;

  @override
  void initState() {
    super.initState();
    _centerLat =
        widget.initialLatitude ?? LocationService.lastPosition?.latitude;
    _centerLng =
        widget.initialLongitude ?? LocationService.lastPosition?.longitude;
    _pinAnimationController = AnimationController(
      vsync: this,
      duration: AppMotion.fast,
      reverseDuration: AppMotion.medium,
    );
    _pinLiftAnimation = CurvedAnimation(
      parent: _pinAnimationController,
      curve: AppMotion.easeOut,
      reverseCurve: AppMotion.easeOutReverse,
    );
    _searchController.addListener(_onSearchChanged);
    _searchFocusNode.addListener(_onSearchFocusChanged);
    final lat = _centerLat;
    final lng = _centerLng;
    if (lat != null && lng != null) {
      unawaited(_reverseGeocode(lat, lng));
    }
    unawaited(_initLocation());
  }

  @override
  void dispose() {
    _idleGeocodeTimer?.cancel();
    _searchTimer?.cancel();
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _searchFocusNode
      ..removeListener(_onSearchFocusChanged)
      ..dispose();
    _pinLiftAnimation.dispose();
    _pinAnimationController.dispose();
    super.dispose();
  }

  void _liftPin() {
    if (!mounted) return;
    if (AppMotion.reduceMotion(context)) {
      _pinAnimationController.value = 0;
      return;
    }
    unawaited(_pinAnimationController.forward());
  }

  void _settlePin() {
    if (!mounted) return;
    if (AppMotion.reduceMotion(context)) {
      _pinAnimationController.value = 0;
      return;
    }
    unawaited(_pinAnimationController.reverse());
  }

  void _onSearchFocusChanged() {
    if (!mounted) return;
    final hasQuery = _searchController.text.trim().isNotEmpty;
    final nextShow = _searchFocusNode.hasFocus && hasQuery;
    if (nextShow != _showSearchResults) {
      setState(() => _showSearchResults = nextShow);
    }
  }

  void _onSearchChanged() {
    if (!mounted || widget.flow == MapPinFlow.pickup) return;
    _searchTimer?.cancel();
    final query = _searchController.text.trim();
    if (query.isEmpty) {
      _searchRequestId++;
      setState(() {
        _isSearching = false;
        _showSearchResults = false;
        _searchResults = const <Place>[];
        _searchError = null;
      });
      return;
    }

    setState(() {
      _isSearching = true;
      _showSearchResults = true;
      _searchError = null;
    });
    _searchTimer = Timer(_searchDelay, () {
      unawaited(_runSearch(query));
    });
  }

  Future<void> _runSearch(String query) async {
    final requestId = ++_searchRequestId;
    final search = widget.searchPlaces ?? MapProvider.searchPlacesResult;
    final result = await search(
      query,
      latitude: _centerLat,
      longitude: _centerLng,
    );
    if (!mounted || requestId != _searchRequestId) return;
    result.fold(
      (_) => setState(() {
        _isSearching = false;
        _searchResults = const <Place>[];
        _searchError =
            'Unable to search right now. Move the map to choose a location.';
      }),
      (places) => setState(() {
        _isSearching = false;
        _searchResults = places;
        _searchError = null;
      }),
    );
  }

  void _clearSearch() {
    _searchTimer?.cancel();
    _searchRequestId++;
    _searchController.clear();
    setState(() {
      _isSearching = false;
      _showSearchResults = false;
      _searchResults = const <Place>[];
      _searchError = null;
    });
  }

  Future<void> _selectSearchResult(Place place) async {
    _poiSelectionId++;
    _geocodeRequestId++;
    _idleGeocodeTimer?.cancel();
    _searchTimer?.cancel();
    _searchRequestId++;
    _searchFocusNode.unfocus();
    _searchController.clear();
    final placeName = place.displayName.trim();
    final fullAddress = place.fullAddress.trim();
    final title = placeName.isNotEmpty
        ? placeName
        : fullAddress.split(',').first.trim();
    final point = (
      (place.latitude * 1e5).roundToDouble() / 1e5,
      (place.longitude * 1e5).roundToDouble() / 1e5,
    );
    _geocodedPoint = point;
    _geocodeFailed = false;
    _hasUserPannedMap = true;
    setState(() {
      _centerLat = place.latitude;
      _centerLng = place.longitude;
      _address = title.isEmpty ? 'Pinned location' : title;
      _subAddress = formatMapPinSubtitle(place);
      _isGeocoding = false;
      _isSearching = false;
      _showSearchResults = false;
    });
    final controller = _mapController;
    if (controller == null) return;
    _isProgrammaticCameraMove = true;
    try {
      await MapProvider.moveCamera(
        controller,
        place.latitude,
        place.longitude,
        zoom: 15.0,
        animate: true,
      );
    } finally {
      _isProgrammaticCameraMove = false;
    }
  }

  Future<void> _selectPoi(Place poi) async {
    if (!mounted || _isPopping) return;
    unawaited(HapticFeedback.selectionClick());
    _idleGeocodeTimer?.cancel();
    _searchFocusNode.unfocus();
    final requestId = ++_geocodeRequestId;
    final selectionId = ++_poiSelectionId;
    bool isCurrent() =>
        mounted &&
        requestId == _geocodeRequestId &&
        selectionId == _poiSelectionId;
    _geocodedPoint = (
      (poi.latitude * 1e5).roundToDouble() / 1e5,
      (poi.longitude * 1e5).roundToDouble() / 1e5,
    );
    _geocodeFailed = false;
    _hasUserPannedMap = true;
    setState(() {
      _centerLat = poi.latitude;
      _centerLng = poi.longitude;
      _address = poi.name;
      _subAddress = poi.category ?? '';
      _isGeocoding = false;
      _showSearchResults = false;
    });
    _settlePin();
    final area = _poiArea(poi);
    await _moveCameraToPoi(poi);
    if (!isCurrent()) return;
    final subtitle = await area;
    if (!isCurrent()) return;
    if (subtitle.isNotEmpty) setState(() => _subAddress = subtitle);
  }

  Future<void> _moveCameraToPoi(Place poi) async {
    final controller = _mapController;
    if (controller == null) return;
    _isProgrammaticCameraMove = true;
    try {
      await MapProvider.moveCamera(
        controller,
        poi.latitude,
        poi.longitude,
        zoom: 16.0,
        animate: true,
      );
    } catch (_) {
      return;
    } finally {
      _isProgrammaticCameraMove = false;
    }
  }

  Future<String> _poiArea(Place poi) async {
    try {
      final place = await _placeFromCoordinates(poi.latitude, poi.longitude);
      return formatMapPinSubtitle(place);
    } catch (_) {
      return '';
    }
  }

  Future<Place?> _placeFromCoordinates(double latitude, double longitude) {
    final lookup =
        widget.placeFromCoordinates ?? MapProvider.getPlaceFromCoordinates;
    return lookup(latitude, longitude);
  }

  Future<void> _initLocation() async {
    if (_centerLat == null || _centerLng == null) {
      final hasLocationAccess =
          await LocationService.getAccessState() == LocationAccessState.ready;
      if (!hasLocationAccess) {
        _popOnce();
        return;
      }
    }

    final pos = _centerLat != null && _centerLng != null
        ? null
        : await () async {
            try {
              return await LocationService.getCurrentPosition();
            } catch (_) {
              return null;
            }
          }();
    if (pos == null && (_centerLat == null || _centerLng == null)) {
      if (mounted) setState(() => _locationUnavailable = true);
      return;
    }
    if (pos != null && mounted) {
      if (!_hasUserPannedMap) {
        setState(() {
          _centerLat = pos.latitude;
          _centerLng = pos.longitude;
        });
        final controller = _mapController;
        if (controller != null) {
          _isProgrammaticCameraMove = true;
          try {
            await MapProvider.moveCamera(
              controller,
              pos.latitude,
              pos.longitude,
              zoom: 15.0,
            );
          } finally {
            _isProgrammaticCameraMove = false;
          }
        }
      }
      if (!_hasUserPannedMap) {
        unawaited(_reverseGeocode(pos.latitude, pos.longitude));
      }
    } else if (mounted && _address == _placeholderAddress) {
      final lat = _centerLat;
      final lng = _centerLng;
      if (lat != null && lng != null) {
        unawaited(_reverseGeocode(lat, lng));
      }
    }
  }

  void _onPoiTap(Place poi) => unawaited(_selectPoi(poi));

  void _onMapCreated(AppMapController controller) {
    _mapController = controller;
    final lat = _centerLat;
    final lng = _centerLng;
    if (lat != null && lng != null) {
      _isProgrammaticCameraMove = true;
      unawaited(
        MapProvider.moveCamera(
          controller,
          lat,
          lng,
          zoom: 15.0,
        ).whenComplete(() => _isProgrammaticCameraMove = false),
      );
      if (!_hasUserPannedMap) {
        unawaited(_reverseGeocode(lat, lng));
      }
    }
  }

  void _onCameraChanged(AppMapController controller) {
    if (_isProgrammaticCameraMove) return;
    _poiSelectionId++;
    _hasUserPannedMap = true;
    _liftPin();
  }

  void _closeSearch() {
    _searchFocusNode.unfocus();
    if (_showSearchResults) {
      setState(() => _showSearchResults = false);
    }
  }

  void _onMapIdle(AppMapController controller) {
    if (_isProgrammaticCameraMove) return;
    _hasUserPannedMap = true;
    _idleGeocodeTimer?.cancel();
    _idleGeocodeTimer = Timer(
      _idleGeocodeDelay,
      () => unawaited(_updateCenterFromCamera(controller)),
    );
  }

  Future<void> _updateCenterFromCamera(AppMapController controller) async {
    if (!mounted) return;
    final center = await MapProvider.getCameraCenter(controller);
    if (!mounted || _isProgrammaticCameraMove) return;
    unawaited(_reverseGeocode(center.latitude, center.longitude));
  }

  Future<void> _reverseGeocode(double lat, double lng) async {
    if (!mounted) return;
    final point = (
      (lat * 1e5).roundToDouble() / 1e5,
      (lng * 1e5).roundToDouble() / 1e5,
    );
    if (point == _geocodedPoint && !_geocodeFailed) {
      _settlePin();
      return;
    }
    _geocodedPoint = point;
    _geocodeFailed = false;
    final requestId = ++_geocodeRequestId;
    setState(() {
      _centerLat = lat;
      _centerLng = lng;
      _address = _resolvingAddress;
      _subAddress = '';
      _isGeocoding = true;
    });
    final place = await () async {
      try {
        return await _placeFromCoordinates(lat, lng);
      } catch (_) {
        return null;
      }
    }();
    if (mounted && requestId == _geocodeRequestId) {
      _geocodeFailed = place == null;
      final placeName = place?.displayName.trim() ?? '';
      final fullAddress = place?.fullAddress.trim() ?? '';
      final addressParts = fullAddress
          .split(',')
          .map((part) => part.trim())
          .where((part) => part.isNotEmpty)
          .toList();
      // Without an address the pin itself still marks the spot, so name it
      // by its coordinates rather than calling it unknown.
      final title = placeName.isNotEmpty
          ? placeName
          : addressParts.firstOrNull ?? 'Pinned location';
      setState(() {
        _address = title;
        _subAddress = place == null
            ? '${lat.toStringAsFixed(5)}, ${lng.toStringAsFixed(5)}'
            : formatMapPinSubtitle(place);
        _centerLat = lat;
        _centerLng = lng;
        _isGeocoding = false;
      });
      _settlePin();
    }
  }

  Future<void> _useCurrentLocation() async {
    if (_isLocatingCurrent) return;
    _poiSelectionId++;
    setState(() => _isLocatingCurrent = true);
    try {
      final position = await () async {
        try {
          return await LocationService.getCurrentPosition();
        } catch (_) {
          return null;
        }
      }();
      if (!mounted) return;
      if (position == null) {
        AppSnackBar.show(
          context,
          'Unable to find your location. Check location access.',
          tone: AppSnackBarTone.error,
        );
        return;
      }

      _hasUserPannedMap = false;
      setState(() {
        _centerLat = position.latitude;
        _centerLng = position.longitude;
      });

      final controller = _mapController;
      if (controller != null) {
        _isProgrammaticCameraMove = true;
        try {
          await MapProvider.moveCamera(
            controller,
            position.latitude,
            position.longitude,
            zoom: 15.0,
            animate: true,
          );
        } finally {
          _isProgrammaticCameraMove = false;
        }
      }
      if (mounted) {
        unawaited(_reverseGeocode(position.latitude, position.longitude));
      }
    } finally {
      if (mounted) setState(() => _isLocatingCurrent = false);
    }
  }

  Future<void> _openDestinationSearch() async {
    if (!mounted || _isOpeningDestinationSearch) return;
    _isOpeningDestinationSearch = true;
    final pickupAddress = [
      if (_hasResolvedAddress) _address,
      if (_subAddress.isNotEmpty) _subAddress,
    ].join(', ');
    try {
      await SearchDestinationRoute(
        pickupAddress: pickupAddress.isNotEmpty ? pickupAddress : null,
        autofocusSearch: true,
        returnToMapPin: true,
      ).push<void>(context);
    } finally {
      _isOpeningDestinationSearch = false;
    }
  }

  bool get _hasResolvedAddress =>
      _address != _placeholderAddress && _address != _resolvingAddress;

  void _popOnce([Object? result]) {
    if (!mounted || _isPopping) return;
    _isPopping = true;
    context.pop(result);
  }

  void _confirmLocation() {
    final lat = _centerLat;
    final lng = _centerLng;
    if (lat == null || lng == null) return;
    unawaited(HapticFeedback.lightImpact());
    final result = Place(
      id: 'pin_${DateTime.now().millisecondsSinceEpoch}',
      name: _address,
      fullAddress: [
        _address,
        if (_subAddress.isNotEmpty) _subAddress,
      ].join(', '),
      latitude: lat,
      longitude: lng,
    );
    _popOnce(result);
  }

  Widget _buildMap(double lat, double lng) {
    final config = _mapConfig ??= MapPinMapConfig(
      latitude: lat,
      longitude: lng,
      onMapCreated: _onMapCreated,
      onCameraChanged: _onCameraChanged,
      onMapIdle: _onMapIdle,
      onPoiTap: _onPoiTap,
    );
    return widget.mapBuilder?.call(context, config) ??
        MapPinMap(config: config, retention: widget.mapRetention);
  }

  @override
  Widget build(BuildContext context) {
    final lat = _centerLat;
    final lng = _centerLng;
    if (lat == null || lng == null) {
      return Scaffold(
        backgroundColor: context.colorScheme.surface,
        appBar: AppBar(
          leading: Center(child: AppMapBackButton(onPressed: _popOnce)),
        ),
        body: _locationUnavailable
            ? AppRetryErrorView(
                title: 'Location unavailable',
                message: 'Turn on location and try again.',
                onRetry: () {
                  setState(() => _locationUnavailable = false);
                  unawaited(_initLocation());
                },
              )
            : Center(
                child: CircularProgressIndicator(
                  color: context.colorScheme.onSurface,
                ),
              ),
      );
    }

    return Scaffold(
      backgroundColor: context.colorScheme.surface,
      resizeToAvoidBottomInset: false,
      body: MapStage(
        child: Stack(
          children: [
            Listener(
              onPointerDown: (_) => _closeSearch(),
              child: _buildMap(lat, lng),
            ),
            Center(
              child: MapStagePin(
                child: AnimatedBuilder(
                  animation: _pinLiftAnimation,
                  builder: (context, child) {
                    final lift = _pinLiftAnimation.value;
                    return Transform.translate(
                      offset: Offset(
                        0,
                        -(MapSelectionMarker.height / 2) - (5 * lift),
                      ),
                      child: child,
                    );
                  },
                  child: widget.flow == MapPinFlow.savedPlace
                      ? const MapSelectionMarker()
                      : HeroMode(
                          enabled: !AppMotion.reduceMotion(context),
                          child: const Hero(
                            tag: BookingRoutes.mapPinHeroTag,
                            child: MapSelectionMarker(),
                          ),
                        ),
                ),
              ),
            ),
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: switch (widget.flow) {
                  MapPinFlow.savedPlace ||
                  MapPinFlow.destination => MapPinSearchBar(
                    controller: _searchController,
                    focusNode: _searchFocusNode,
                    hasQuery: _searchController.text.isNotEmpty,
                    isSearching: _isSearching,
                    showResults: _showSearchResults,
                    results: _searchResults,
                    errorMessage: _searchError,
                    onBack: _popOnce,
                    onClear: _clearSearch,
                    onSelectPlace: (place) =>
                        unawaited(_selectSearchResult(place)),
                  ),
                  MapPinFlow.pickup => SizedBox(
                    height: 52,
                    child: Stack(
                      children: [
                        Positioned.fill(
                          left: AppSize.minimumTouchTarget + 8,
                          right: 0,
                          child: _buildDestinationSearchField(context),
                        ),
                        Positioned(
                          left: 0,
                          top: 2,
                          child: AppMapBackButton(onPressed: _popOnce),
                        ),
                      ],
                    ),
                  ),
                },
              ),
            ),
            Align(
              alignment: Alignment.bottomCenter,
              child: MapStageSheet(
                child: MapPinBottomSheet(
                  locationLabel: widget.flow.locationLabel,
                  confirmationLabel: widget.flow.confirmationLabel,
                  helperText: widget.flow == MapPinFlow.savedPlace
                      ? 'Drag map to adjust pin'
                      : null,
                  address: _address,
                  subAddress: _subAddress,
                  isGeocoding: _isGeocoding,
                  isLocatingCurrent: _isLocatingCurrent,
                  onUseCurrentLocation: () => unawaited(_useCurrentLocation()),
                  onConfirm: _confirmLocation,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDestinationSearchField(BuildContext context) {
    final colors = context.colorScheme;
    return Semantics(
      button: true,
      label: 'Search destination',
      hint: 'Opens destination search',
      child: HeroMode(
        enabled: !AppMotion.reduceMotion(context),
        child: Hero(
          tag: BookingRoutes.searchBarHeroTag,
          createRectTween: (begin, end) => RectTween(begin: begin, end: end),
          child: Material(
            color: colors.surface.withValues(alpha: 0),
            child: InkWell(
              onTap: () => unawaited(_openDestinationSearch()),
              borderRadius: BorderRadius.circular(AppRadius.pill),
              enableFeedback: false,
              splashFactory: NoSplash.splashFactory,
              overlayColor: AppQuietInteraction.focusOverlay(
                colors.primary,
                alpha: 0.08,
              ),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: colors.surface,
                  border: Border.all(color: colors.outlineVariant),
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Row(
                  children: [
                    SizedBox(
                      width: AppSize.minimumTouchTarget,
                      height: AppSize.minimumTouchTarget,
                      child: Center(
                        child: AppIcon(
                          AppIcons.search,
                          color: colors.onSurface,
                          size: 20,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      'Search destination',
                      style: context.textStyles.bodyLarge?.copyWith(
                        color: colors.onSurfaceVariant,
                        fontSize: 15,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
