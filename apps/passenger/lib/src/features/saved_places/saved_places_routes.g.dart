// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'saved_places_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$savedPlacesRoute, $addCategoryRoute];

RouteBase get $savedPlacesRoute => GoRouteData.$route(
  path: '/passenger/account/saved-places',
  name: 'SavedPlaces',
  hasOverriddenOnExit: false,
  factory: $SavedPlacesRoute._fromState,
);

mixin $SavedPlacesRoute on GoRouteData {
  static SavedPlacesRoute _fromState(GoRouterState state) =>
      const SavedPlacesRoute();

  @override
  String get location =>
      GoRouteData.$location('/passenger/account/saved-places');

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

RouteBase get $addCategoryRoute => GoRouteData.$route(
  path: '/passenger/home/add-category',
  name: 'AddCategory',
  hasOverriddenOnExit: false,
  factory: $AddCategoryRoute._fromState,
);

mixin $AddCategoryRoute on GoRouteData {
  static AddCategoryRoute _fromState(GoRouterState state) =>
      AddCategoryRoute($extra: state.extra as Object?);

  AddCategoryRoute get _self => this as AddCategoryRoute;

  @override
  String get location => GoRouteData.$location('/passenger/home/add-category');

  @override
  void go(BuildContext context) => context.go(location, extra: _self.$extra);

  @override
  Future<T?> push<T>(BuildContext context) =>
      context.push<T>(location, extra: _self.$extra);

  @override
  void pushReplacement(BuildContext context) =>
      context.pushReplacement(location, extra: _self.$extra);

  @override
  void replace(BuildContext context) =>
      context.replace(location, extra: _self.$extra);
}
