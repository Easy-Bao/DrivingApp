// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'profile_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [
  $driverPersonalDetailsRoute,
  $driverVehicleInformationRoute,
  $driverDocumentsRoute,
  $driverVerificationRoute,
];

RouteBase get $driverPersonalDetailsRoute => GoRouteData.$route(
  path: '/driver/account/personal-details',
  name: 'DriverPersonalDetails',
  hasOverriddenOnExit: false,
  factory: $DriverPersonalDetailsRoute._fromState,
);

mixin $DriverPersonalDetailsRoute on GoRouteData {
  static DriverPersonalDetailsRoute _fromState(GoRouterState state) =>
      const DriverPersonalDetailsRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/personal-details');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $driverVehicleInformationRoute => GoRouteData.$route(
  path: '/driver/account/vehicle-information',
  name: 'DriverVehicleInformation',
  hasOverriddenOnExit: false,
  factory: $DriverVehicleInformationRoute._fromState,
);

mixin $DriverVehicleInformationRoute on GoRouteData {
  static DriverVehicleInformationRoute _fromState(GoRouterState state) =>
      const DriverVehicleInformationRoute();

  @override
  String get location =>
      GoRouteData.$location('/driver/account/vehicle-information');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

RouteBase get $driverDocumentsRoute => GoRouteData.$route(
  path: '/driver/account/documents',
  name: 'DriverDocuments',
  hasOverriddenOnExit: false,
  factory: $DriverDocumentsRoute._fromState,
);

mixin $DriverDocumentsRoute on GoRouteData {
  static DriverDocumentsRoute _fromState(GoRouterState state) =>
      DriverDocumentsRoute(
        open: _$convertMapValue(
          'open',
          state.uri.queryParameters,
          _$DriverDocumentTypeEnumMap._$fromName,
        ),
      );

  DriverDocumentsRoute get _self => this as DriverDocumentsRoute;

  @override
  String get location => GoRouteData.$location(
    '/driver/account/documents',
    queryParams: {
      if (_self.open != null) 'open': _$DriverDocumentTypeEnumMap[_self.open!],
    },
  );

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}

const _$DriverDocumentTypeEnumMap = {
  DriverDocumentType.driverLicense: 'driver-license',
  DriverDocumentType.vehicleRegistration: 'vehicle-registration',
  DriverDocumentType.vehiclePhoto: 'vehicle-photo',
  DriverDocumentType.facePhoto: 'face-photo',
};

T? _$convertMapValue<T>(
  String key,
  Map<String, String> map,
  T? Function(String) converter,
) {
  final value = map[key];
  return value == null ? null : converter(value);
}

extension<T extends Enum> on Map<T, String> {
  T? _$fromName(String? value) =>
      entries.where((element) => element.value == value).firstOrNull?.key;
}

RouteBase get $driverVerificationRoute => GoRouteData.$route(
  path: '/driver/verification',
  name: 'DriverVerification',
  hasOverriddenOnExit: false,
  factory: $DriverVerificationRoute._fromState,
);

mixin $DriverVerificationRoute on GoRouteData {
  static DriverVerificationRoute _fromState(GoRouterState state) =>
      const DriverVerificationRoute();

  @override
  String get location => GoRouteData.$location('/driver/verification');

  @override
  void go(BuildContext context) => context.go(location);

  @override
  Future<T?> push<T>(BuildContext context) => context.push<T>(location);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location);

  @override
  void replace(BuildContext context) => context.replace(location);
}
