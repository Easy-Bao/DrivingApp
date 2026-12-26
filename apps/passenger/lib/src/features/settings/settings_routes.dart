import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:shared_pages/shared_pages.dart';

part 'settings_routes.g.dart';

abstract final class SettingsRoutes {
  static const String changePassword = 'ChangePassword';
  static const String changePasswordPath = 'settings/security/password';
  static const String fullChangePasswordPath =
      '${AppRoutes.passengerModulePath}$changePasswordPath';
  static const String deleteAccount = 'DeleteAccount';
  static const String deleteAccountPath = 'settings/security/delete-account';
  static const String fullDeleteAccountPath =
      '${AppRoutes.passengerModulePath}$deleteAccountPath';
}

List<RouteBase> get settingsRoutes => $appRoutes;

@TypedGoRoute<ChangePasswordRoute>(
  path: SettingsRoutes.fullChangePasswordPath,
  name: SettingsRoutes.changePassword,
)
class ChangePasswordRoute extends GoRouteData with $ChangePasswordRoute {
  const ChangePasswordRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppChangePasswordPage(
          onBack: () => context.pop(),
          onSubmit: (currentPassword, newPassword) => context
              .dependencies
              .settings
              .accountSecurityRepository
              .changePassword(
                currentPassword: currentPassword,
                newPassword: newPassword,
              ),
          onChanged: () => context.pop(),
        ),
      );
}

@TypedGoRoute<DeleteAccountRoute>(
  path: SettingsRoutes.fullDeleteAccountPath,
  name: SettingsRoutes.deleteAccount,
)
class DeleteAccountRoute extends GoRouteData with $DeleteAccountRoute {
  const DeleteAccountRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppDeleteAccountPage(
          onBack: () => context.pop(),
          onSubmit: (password) => context
              .dependencies
              .settings
              .accountSecurityRepository
              .deleteAccount(password: password),
          onDeleted: () {
            BlocProvider.of<SessionBloc>(context)
                .add(const SessionLogoutRequested());
            context.pop();
          },
        ),
      );
}
