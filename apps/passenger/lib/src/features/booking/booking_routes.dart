import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router/go_router.dart';
import 'package:maps/maps.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/route_query_codecs.dart';
import 'package:passenger/src/features/booking/presentation/bloc/booking/booking_bloc.dart';
import 'package:passenger/src/features/booking/presentation/bloc/live_map/live_map_bloc.dart';
import 'package:passenger/src/features/booking/presentation/pages/destination_map_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/finding_driver_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/map_pin_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/ride_selection_page.dart';
import 'package:passenger/src/features/booking/presentation/pages/search_destination_page.dart';
import 'package:passenger/src/features/booking/presentation/widgets/destination_search_map.dart';
import 'package:passenger/src/features/home/home_routes.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';

part 'booking_routes.g.dart';

abstract final class BookingRoutes {
  static const String searchDestination = 'SearchDestination';
  static const String searchDestinationPath = 'home/search';
  static const String fullSearchDestinationPath =
      '${AppRoutes.passengerModulePath}$searchDestinationPath';
  static const String searchBarHeroTag = 'search_bar_field';
  static const String destinationMap = 'DestinationMap';
  static const String destinationMapPath = 'home/activity-detail';
  static const String fullDestinationMapPath =
      '${AppRoutes.passengerModulePath}$destinationMapPath';
  static const String mapPin = 'MapPin';
  static const String mapPinPath = 'home/map-pin';
  static const String fullMapPinPath =
      '${AppRoutes.passengerModulePath}$mapPinPath';
  static const String mapPinHeroTag = 'map_pin_button';
  static const String rideSelection = 'RideSelection';
  static const String rideSelectionPath = 'home/ride-selection';
  static const String fullRideSelectionPath =
      '${AppRoutes.passengerModulePath}$rideSelectionPath';
  static const String findingDriver = 'FindingDriver';
  static const String findingDriverPath = 'home/finding-driver';
  static const String fullFindingDriverPath =
      '${AppRoutes.passengerModulePath}$findingDriverPath';
}

List<RouteBase> get bookingRoutes => $appRoutes;

final class RideSelectionRouteExtra {
  const RideSelectionRouteExtra({
    required this.destination,
    this.distance,
    this.duration,
    this.distanceKm,
    this.tipAmount = 0,
    this.notes = '',
  });

  final Place destination;
  final String? distance;
  final String? duration;
  final double? distanceKm;
  final int tipAmount;
  final String notes;
}

final class FindingDriverRouteExtra {
  const FindingDriverRouteExtra({
    required this.fare,
    this.baseFare,
    this.tipAmount,
    required this.destination,
    required this.distance,
    required this.duration,
    this.distanceKm,
    this.durationMinutes,
    this.pickupLat,
    this.pickupLng,
    this.pickupAddress,
    this.passengerNote = '',
  });

  final double fare;
  final double? baseFare;
  final int? tipAmount;
  final Place destination;
  final String distance;
  final String duration;
  final double? distanceKm;
  final double? durationMinutes;
  final double? pickupLat;
  final double? pickupLng;
  final String? pickupAddress;
  final String passengerNote;
}

@TypedGoRoute<SearchDestinationRoute>(
  path: BookingRoutes.fullSearchDestinationPath,
  name: BookingRoutes.searchDestination,
)
class SearchDestinationRoute extends GoRouteData with $SearchDestinationRoute {
  const SearchDestinationRoute({
    @TypedQueryParameter(name: 'pickupAddress') this.pickupAddress,
    @TypedQueryParameter<bool>(
      name: 'focus',
      encoder: encodeQueryFlag,
      decoder: decodeQueryFlag,
      compare: compareQueryFlag,
    )
    this.autofocusSearch = false,
    @TypedQueryParameter<bool>(
      name: 'returnToMapPin',
      encoder: encodeQueryFlag,
      decoder: decodeQueryFlag,
      compare: compareQueryFlag,
    )
    this.returnToMapPin = false,
    this.$extra,
  });

  final String? pickupAddress;
  final bool autofocusSearch;
  final bool returnToMapPin;
  final DestinationSearchMapRetention? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.fade(
        key: state.pageKey,
        name: state.name,
        child: SearchDestinationPage(
          pickupAddress: pickupAddress,
          autofocusSearch: autofocusSearch,
          returnToMapPin: returnToMapPin,
          lifecycleCoordinator: context.dependencies.lifecycleCoordinator,
          mapRetention: $extra,
        ),
      );
}

@TypedGoRoute<DestinationMapRoute>(
  path: BookingRoutes.fullDestinationMapPath,
  name: BookingRoutes.destinationMap,
)
class DestinationMapRoute extends GoRouteData with $DestinationMapRoute {
  const DestinationMapRoute({this.lat, this.lng, this.title, this.subtitle});

  final double? lat;
  final double? lng;
  final String? title;
  final String? subtitle;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final data = RoutePayload.from(
      extra: state.extra,
      queryParameters: state.uri.queryParameters,
    );
    final latitude = lat ?? data.doubleValue('lat');
    final longitude = lng ?? data.doubleValue('lng');
    final child = latitude == null || longitude == null
        ? const _BookingUnavailablePage(
            message: 'Location data is unavailable.',
          )
        : DestinationMapPage(
            placeName: title ?? data.string('title') ?? 'Location',
            placeSubtitle: subtitle ?? data.string('subtitle') ?? '',
            destinationLat: latitude,
            destinationLng: longitude,
          );
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

@TypedGoRoute<MapPinRoute>(
  path: BookingRoutes.fullMapPinPath,
  name: BookingRoutes.mapPin,
)
class MapPinRoute extends GoRouteData with $MapPinRoute {
  const MapPinRoute({
    @TypedQueryParameter<bool>(
      name: 'savedPlace',
      encoder: encodeQueryFlag,
      decoder: decodeQueryFlag,
      compare: compareQueryFlag,
    )
    this.savedPlace = false,
    @TypedQueryParameter<bool>(
      name: 'destination',
      encoder: encodeQueryFlag,
      decoder: decodeQueryFlag,
      compare: compareQueryFlag,
    )
    this.destination = false,
  });

  const MapPinRoute.pickup() : savedPlace = false, destination = false;

  const MapPinRoute.destination() : savedPlace = false, destination = true;

  const MapPinRoute.savedPlace() : savedPlace = true, destination = false;

  final bool savedPlace;
  final bool destination;

  MapPinFlow get flow => savedPlace
      ? MapPinFlow.savedPlace
      : destination
      ? MapPinFlow.destination
      : MapPinFlow.pickup;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.modal(
        key: state.pageKey,
        name: state.name,
        child: MapPinPage(
          flow: flow,
          mapRetention: context.dependencies.booking.mapPinMapRetention,
        ),
      );
}

@TypedGoRoute<RideSelectionRoute>(
  path: BookingRoutes.fullRideSelectionPath,
  name: BookingRoutes.rideSelection,
)
class RideSelectionRoute extends GoRouteData with $RideSelectionRoute {
  const RideSelectionRoute({
    @TypedQueryParameter(name: 'pickupAddress') this.pickupAddress,
    @TypedQueryParameter(name: 'pickupLat') this.pickupLat,
    @TypedQueryParameter(name: 'pickupLng') this.pickupLng,
    @TypedQueryParameter(name: 'destinationId') this.destinationId,
    @TypedQueryParameter(name: 'destinationName') this.destinationName,
    @TypedQueryParameter(name: 'destinationAddress') this.destinationAddress,
    @TypedQueryParameter(name: 'destinationLat') this.destinationLat,
    @TypedQueryParameter(name: 'destinationLng') this.destinationLng,
    this.$extra,
  });

  final String? pickupAddress;
  final double? pickupLat;
  final double? pickupLng;
  final String? destinationId;
  final String? destinationName;
  final String? destinationAddress;
  final double? destinationLat;
  final double? destinationLng;
  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final extra = $extra;
    final Widget child;
    if (extra is RideSelectionRouteExtra) {
      child = BlocProvider<ProfileCubit>.value(
        value: dependencies.profile.profileCubit,
        child: BlocProvider<BookingBloc>.value(
          value: dependencies.booking.bookingBloc,
          child: RideSelectionPage(
            destination: extra.destination,
            distance: extra.distance,
            duration: extra.duration,
            distanceKm: extra.distanceKm,
            initialTipAmount: extra.tipAmount,
            initialNotes: extra.notes,
            pickupLatitude: pickupLat,
            pickupLongitude: pickupLng,
            pickupAddress: pickupAddress,
            fareRepository: dependencies.booking.fareRepository,
          ),
        ),
      );
    } else {
      final data = RoutePayload.from(
        extra: extra,
        queryParameters: state.uri.queryParameters,
      );
      final destination = extra is Place
          ? extra
          : data.object<Place>('destination') ?? _destinationFromQuery();
      if (destination == null) {
        child = const _BookingUnavailablePage(
          message: 'Trip route data is unavailable.',
        );
      } else {
        child = BlocProvider<ProfileCubit>.value(
          value: dependencies.profile.profileCubit,
          child: BlocProvider<BookingBloc>.value(
            value: dependencies.booking.bookingBloc,
            child: RideSelectionPage(
              destination: destination,
              distance: data.string('distance'),
              duration: data.string('duration'),
              distanceKm: data.doubleValue('distanceKm'),
              initialTipAmount: data.intValue('tipAmount') ?? 0,
              initialNotes: data.string('notes') ?? '',
              pickupLatitude: pickupLat ?? data.doubleValue('pickupLat'),
              pickupLongitude: pickupLng ?? data.doubleValue('pickupLng'),
              pickupAddress: pickupAddress ?? data.string('pickupAddress'),
              fareRepository: dependencies.booking.fareRepository,
            ),
          ),
        );
      }
    }

    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }

  Place? _destinationFromQuery() {
    final name = destinationName?.trim();
    final latitude = destinationLat;
    final longitude = destinationLng;
    if (name == null || name.isEmpty || latitude == null || longitude == null) {
      return null;
    }
    return Place(
      id: destinationId ?? name,
      name: name,
      fullAddress: destinationAddress ?? name,
      latitude: latitude,
      longitude: longitude,
    );
  }
}

@TypedGoRoute<FindingDriverRoute>(
  path: BookingRoutes.fullFindingDriverPath,
  name: BookingRoutes.findingDriver,
)
class FindingDriverRoute extends GoRouteData with $FindingDriverRoute {
  const FindingDriverRoute({this.$extra});

  final Object? $extra;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final FindingDriverRouteExtra? resolved = switch ($extra) {
      final FindingDriverRouteExtra extra => extra,
      _ => _findingDriverExtraFromLegacy($extra),
    };

    final Widget child;
    if (resolved == null) {
      child = const _BookingUnavailablePage(
        message: 'Fare and trip data are unavailable.',
      );
    } else if (resolved.fare <= 0) {
      child = const _BookingUnavailablePage(
        message: 'Fare and trip data are unavailable.',
      );
    } else {
      child = BlocProvider<LiveMapBloc>(
        create: (_) => dependencies.booking.createLiveMapBloc(),
        child: FindingDriverPage(
          fare: resolved.fare,
          baseFare: resolved.baseFare,
          tipAmount: resolved.tipAmount,
          destination: resolved.destination,
          distance: resolved.distance,
          duration: resolved.duration,
          distanceKm: resolved.distanceKm,
          durationMinutes: resolved.durationMinutes,
          pickupLatitude: resolved.pickupLat,
          pickupLongitude: resolved.pickupLng,
          pickupAddress: resolved.pickupAddress,
          passengerNote: resolved.passengerNote,
          profileRepository: dependencies.driverProfile.repository,
          driverRepository: dependencies.booking.driverRepository,
          lifecycleCoordinator: dependencies.lifecycleCoordinator,
          bookingBloc: dependencies.booking.bookingBloc,
        ),
      );
    }

    return AppTransitionPage<void>.modal(
      key: state.pageKey,
      name: state.name,
      child: child,
    );
  }
}

FindingDriverRouteExtra? _findingDriverExtraFromLegacy(Object? extra) {
  final data = RoutePayload.from(extra: extra);
  final destination = data.object<Place>('destination');
  final fare = data.doubleValue('fare');
  final distance = data.string('distance');
  final duration = data.string('duration');
  if (destination == null ||
      fare == null ||
      fare <= 0 ||
      distance == null ||
      duration == null) {
    return null;
  }
  return FindingDriverRouteExtra(
    fare: fare,
    baseFare: data.doubleValue('baseFare'),
    tipAmount: data.intValue('tipAmount'),
    destination: destination,
    distance: distance,
    duration: duration,
    distanceKm: data.doubleValue('distanceKm'),
    durationMinutes: data.doubleValue('durationMinutes'),
    pickupLat: data.doubleValue('pickupLat'),
    pickupLng: data.doubleValue('pickupLng'),
    pickupAddress: data.string('pickupAddress'),
    passengerNote: data.string('passengerNote') ?? '',
  );
}

class _BookingUnavailablePage extends StatelessWidget {
  const _BookingUnavailablePage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              const HomeRoute().go(context);
            }
          },
          icon: const Icon(Icons.arrow_back),
        ),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xxl),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
