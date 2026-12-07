// GENERATED CODE - DO NOT MODIFY BY HAND

// ignore_for_file: unnecessary_cast

part of 'chat_routes.dart';

// **************************************************************************
// GoRouterGenerator
// **************************************************************************

List<RouteBase> get $appRoutes => [$driverChatRoute];

RouteBase get $driverChatRoute => GoRouteData.$route(
  path: '/passenger/activity/driver-chat',
  name: 'DriverChat',
  hasOverriddenOnExit: false,
  factory: $DriverChatRoute._fromState,
);

mixin $DriverChatRoute on GoRouteData {
  static DriverChatRoute _fromState(GoRouterState state) =>
      DriverChatRoute($extra: state.extra as Object?);

  DriverChatRoute get _self => this as DriverChatRoute;

  @override
  String get location =>
      GoRouteData.$location('/passenger/activity/driver-chat');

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
