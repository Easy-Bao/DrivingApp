import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/navigation/safe_navigation.dart';
import 'package:passenger/src/features/booking/booking_routes.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place.dart';
import 'package:passenger/src/features/saved_places/domain/entities/saved_place_identity.dart';
import 'package:passenger/src/features/saved_places/presentation/widgets/add_saved_place_widgets.dart';

class const AddCategoryPage({
  super.key,
  this.initialPlace,
  this.initialLabel,
  this.initialIconName,
  this.isEditing = false,
  this.takenLabels = const [],
  this.mapPreviewBuilder,
  this.pickLocation,
}) extends StatefulWidget {
  final Place? initialPlace;
  final String? initialLabel;
  final String? initialIconName;
  final bool isEditing;

  /// Names other saved places already use.
  final Iterable<String> takenLabels;
  final WidgetBuilder? mapPreviewBuilder;

  /// Lets the passenger move the pin. Defaults to the map pin screen.
  final Future<Place?> Function(BuildContext context)? pickLocation;

  @override
  State<AddCategoryPage> createState() => _AddCategoryPageState();
}

class _AddCategoryPageState extends State<AddCategoryPage> {
  final TextEditingController _controller = TextEditingController();
  Place? _place;
  IconData _selectedIcon = LucideIcons.heart;
  bool _isLocationPinned = false;
  bool _isLoadingLocation = true;
  bool _isSaving = false;
  double _lat = 0.0;
  double _lng = 0.0;
  String? _nameError;
  String _typedName = '';
  bool _hasRawText = false;
  AppMapController? _mapController;
  MapPointAnnotationManager? _pinAnnotationManager;
  int _pinRequestId = 0;
  Widget? _cachedMapView;

  @override
  void initState() {
    super.initState();
    final initialPlace = widget.initialPlace;
    _place = initialPlace;
    final defaultLabel = widget.initialLabel ?? initialPlace?.name;
    if (defaultLabel != null) {
      _controller.text = defaultLabel;
      _typedName = defaultLabel.trim();
      _hasRawText = defaultLabel.isNotEmpty;
    }
    if (widget.initialIconName case final iconName?) {
      _selectedIcon = _iconDataFromName(iconName);
    }
    _controller.addListener(_handleNameChanged);
    if (initialPlace != null) {
      _lat = initialPlace.latitude;
      _lng = initialPlace.longitude;
      _isLocationPinned = true;
      _isLoadingLocation = false;
    } else {
      unawaited(_initLocation());
    }
  }

  @override
  void dispose() {
    _pinRequestId++;
    unawaited(MapProvider.clearAnnotations(_pinAnnotationManager));
    _controller.removeListener(_handleNameChanged);
    _controller.dispose();
    super.dispose();
  }

  void _handleNameChanged() {
    if (!mounted) return;
    final hasRawText = _controller.text.isNotEmpty;
    final trimmed = _controller.text.trim();
    final shouldClearError = _nameError != null && trimmed.isNotEmpty;
    if (_typedName == trimmed &&
        _hasRawText == hasRawText &&
        !shouldClearError) {
      return;
    }
    setState(() {
      _typedName = trimmed;
      _hasRawText = hasRawText;
      if (shouldClearError) {
        _nameError = null;
      }
    });
  }

  void _clearName() {
    _controller.clear();
  }

  void _applyPreset(SavedPlacePreset preset) {
    _controller.value = TextEditingValue(
      text: preset.label,
      selection: TextSelection.collapsed(offset: preset.label.length),
    );
    setState(() {
      _typedName = preset.label;
      _hasRawText = preset.label.isNotEmpty;
      _selectedIcon = preset.icon;
      _nameError = null;
    });
  }

  Future<void> _initLocation() async {
    try {
      final position = await LocationService.getCurrentPosition();
      if (!mounted) return;
      if (position != null) {
        setState(() {
          _lat = position.latitude;
          _lng = position.longitude;
          _isLocationPinned = true;
          _isLoadingLocation = false;
        });
        final controller = _mapController;
        if (controller != null) {
          await MapProvider.moveCamera(controller, _lat, _lng, zoom: 14.0);
          if (!mounted) return;
          await _syncPinnedMarker();
        }
      } else {
        setState(() {
          _isLocationPinned = false;
          _isLoadingLocation = false;
        });
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLocationPinned = false;
        _isLoadingLocation = false;
      });
    }
  }

  void _onMapCreated(AppMapController controller) {
    _mapController = controller;
    if (_isLocationPinned) {
      unawaited(_syncPinnedMarker());
    }
  }

  Future<void> _syncPinnedMarker() async {
    final controller = _mapController;
    if (!mounted || controller == null || !_isLocationPinned) return;

    final requestId = ++_pinRequestId;
    final color = context.colorScheme.onSurface;
    final existingManager = _pinAnnotationManager;
    if (existingManager != null) {
      await MapProvider.replaceMarker(
        existingManager,
        _lat,
        _lng,
        isOrigin: false,
        color: color,
      );
      return;
    }

    final manager = await MapProvider.addMarker(
      controller,
      _lat,
      _lng,
      isOrigin: false,
      color: color,
    );
    if (!mounted || requestId != _pinRequestId) {
      await MapProvider.clearAnnotations(manager);
      return;
    }
    _pinAnnotationManager = manager;
  }

  Future<void> _adjustPin() async {
    final pick = widget.pickLocation ?? _pickFromMap;
    final picked = await pick(context);
    if (picked == null || !mounted) return;
    setState(() {
      _place = picked;
      _lat = picked.latitude;
      _lng = picked.longitude;
      _isLocationPinned = true;
      _isLoadingLocation = false;
    });
    final controller = _mapController;
    if (controller == null) return;
    await MapProvider.moveCamera(controller, _lat, _lng, zoom: 14.0);
    if (!mounted) return;
    await _syncPinnedMarker();
  }

  static Future<Place?> _pickFromMap(BuildContext context) =>
      context.pushNamed<Place>(
        BookingRoutes.mapPin,
        queryParameters: {'savedPlace': '1'},
      );

  void _handleSave() {
    if (_isSaving) return;
    final label = _controller.text.trim();

    if (label.isEmpty) {
      setState(() => _nameError = 'Enter a name for this place.');
      return;
    }

    if (isSavedPlaceLabelTaken(widget.takenLabels, label)) {
      setState(() => _nameError = 'You already have a place with this name.');
      return;
    }

    if (!_isLocationPinned) {
      _showFailureSnackBar('Pin a location on the map before saving.');
      return;
    }

    _isSaving = true;
    final newPlace = SavedPlace(
      label: label,
      iconName: _iconNameFromData(_selectedIcon),
      latitude: _lat,
      longitude: _lng,
      savedAddress: _place?.fullAddress ?? label,
    );

    context.pop(newPlace);
  }

  void _showFailureSnackBar(String message) {
    AppSnackBar.show(context, message, tone: AppSnackBarTone.error);
  }

  String _iconNameFromData(IconData icon) {
    for (final option in savedPlaceIconOptions) {
      if (option.icon == icon) return option.name;
    }
    return 'map_pin';
  }

  IconData _iconDataFromName(String name) {
    for (final option in savedPlaceIconOptions) {
      if (option.name == name) return option.icon;
    }
    return LucideIcons.map_pin;
  }

  List<SavedPlacePreset> _availablePresets() {
    if (widget.isEditing) return const <SavedPlacePreset>[];
    return [
      for (final preset in savedPlaceQuickPresets)
        if (!isSavedPlaceLabelTaken(widget.takenLabels, preset.label)) preset,
    ];
  }

  String? _matchingPresetName(List<SavedPlacePreset> presets) {
    final normalized = _typedName.toLowerCase();
    if (normalized.isEmpty) return null;
    for (final preset in presets) {
      if (preset.label.toLowerCase() == normalized) return preset.name;
    }
    return null;
  }

  Widget _getMapView(BuildContext context) {
    final customBuilder = widget.mapPreviewBuilder;
    if (customBuilder != null) {
      return customBuilder(context);
    }
    return _cachedMapView ??= MapProvider.buildMapView(
      latitude: _lat,
      longitude: _lng,
      zoom: 14.0,
      interactive: false,
      onMapCreated: _onMapCreated,
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final animationDuration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 180);
    final canSave = !_isLoadingLocation && _isLocationPinned;
    final addressLabel =
        _place?.fullAddress ??
        (_isLoadingLocation
            ? 'Finding your location...'
            : _isLocationPinned
            ? 'Location pinned'
            : 'Location unavailable');
    final previewTitle = _typedName.isNotEmpty
        ? _typedName
        : (_isLoadingLocation
              ? 'Finding location'
              : _isLocationPinned
              ? 'Selected location'
              : 'Location needed');
    final availablePresets = _availablePresets();
    final selectedPresetName = _matchingPresetName(availablePresets);

    final mapContent = _isLoadingLocation
        ? Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox.square(
                  dimension: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: colorScheme.onSurface,
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  'Finding your location...',
                  style: textStyles.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          )
        : _isLocationPinned
        ? _getMapView(context)
        : SavedPlaceLocationUnavailableView(
            onRetry: () {
              setState(() => _isLoadingLocation = true);
              unawaited(_initLocation());
            },
          );

    return Scaffold(
      backgroundColor: context.canvasColor,
      appBar: AppBar(
        backgroundColor: context.canvasColor,
        scrolledUnderElevation: 0,
        leading: IconButton(
          onPressed: () => context.popOrGo(HomeRoutes.home),
          tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
          style: AppQuietInteraction.iconButtonStyle(colorScheme),
          icon: Icon(LucideIcons.x, color: colorScheme.onSurface, size: 20),
        ),
        title: Text(
          widget.isEditing ? 'Edit place' : 'Add place',
          style: textStyles.titleMedium?.copyWith(
            fontWeight: FontWeight.w500,
            letterSpacing: -0.2,
            color: colorScheme.onSurface,
          ),
        ),
        centerTitle: true,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Divider(
            height: 1,
            thickness: 1,
            color: colorScheme.outlineVariant.withValues(alpha: 0.7),
          ),
        ),
      ),
      bottomNavigationBar: SavedPlaceSaveBar(
        isEditing: widget.isEditing,
        canSave: canSave,
        isLoadingLocation: _isLoadingLocation,
        onSave: _handleSave,
      ),
      body: SafeArea(
        top: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360
                ? AppLayout.pagePadding
                : AppLayout.pagePaddingWide;
            return SingleChildScrollView(
              key: const ValueKey<String>('add-place-scroll'),
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.lg,
                horizontalPadding,
                AppSpacing.xxxl,
              ),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const SavedPlaceFieldLabel('Location'),
                      const SizedBox(height: AppSpacing.sm),
                      SavedPlaceLocationPreviewCard(
                        previewTitle: previewTitle,
                        addressLabel: addressLabel,
                        selectedIcon: _selectedIcon,
                        isLoadingLocation: _isLoadingLocation,
                        isLocationPinned: _isLocationPinned,
                        mapContent: mapContent,
                        onAdjustPin: () => unawaited(_adjustPin()),
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      const SavedPlaceFieldLabel('Details'),
                      const SizedBox(height: AppSpacing.sm),
                      SavedPlaceNameCard(
                        controller: _controller,
                        hasText: _hasRawText,
                        nameError: _nameError,
                        canSave: canSave,
                        availablePresets: availablePresets,
                        selectedPresetName: selectedPresetName,
                        onSubmitted: _handleSave,
                        onClear: _clearName,
                        onPresetSelected: _applyPreset,
                      ),
                      const SizedBox(height: AppSpacing.xxl),
                      const SavedPlaceFieldLabel('Icon'),
                      const SizedBox(height: AppSpacing.sm),
                      SavedPlaceIconPicker(
                        selectedIcon: _selectedIcon,
                        animationDuration: animationDuration,
                        onSelected: (icon) =>
                            setState(() => _selectedIcon = icon),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
