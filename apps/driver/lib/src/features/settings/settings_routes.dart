import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';

part 'settings_routes.g.dart';

abstract final class SettingsRoutes {
  static const String pathPrefix = 'account/settings/';

  static const String changePassword = 'DriverChangePassword';
  static const String changePasswordPath = '${pathPrefix}security/password';
  static const String fullChangePasswordPath =
      '${AppRoutes.driverModulePath}$changePasswordPath';
}

List<RouteBase> get settingsRoutes => $appRoutes;

@TypedGoRoute<DriverChangePasswordRoute>(
  path: SettingsRoutes.fullChangePasswordPath,
  name: SettingsRoutes.changePassword,
)
class DriverChangePasswordRoute extends GoRouteData
    with $DriverChangePasswordRoute {
  const DriverChangePasswordRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: AppChangePasswordPage(
        onBack: () => context.pop(),
        onSubmit: (currentPassword, newPassword) =>
            dependencies.settings.accountSecurityRepository.changePassword(
              currentPassword: currentPassword,
              newPassword: newPassword,
            ),
        onChanged: () => context.pop(),
      ),
    );
  }
}
