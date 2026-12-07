import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/settings/presentation/driver_help_topics.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';
import 'package:url_launcher/url_launcher.dart';

part 'settings_routes.g.dart';

abstract final class SettingsRoutes {
  static const String pathPrefix = 'account/settings/';

  static const String terms = 'DriverTermsOfService';
  static const String termsPath = '${pathPrefix}terms';
  static const String fullTermsPath = '${AppRoutes.driverModulePath}$termsPath';
  static const String privacy = 'DriverPrivacyPolicy';
  static const String privacyPath = '${pathPrefix}privacy';
  static const String fullPrivacyPath =
      '${AppRoutes.driverModulePath}$privacyPath';
  static const String help = 'DriverHelpAndSupport';
  static const String helpPath = '${pathPrefix}help';
  static const String fullHelpPath = '${AppRoutes.driverModulePath}$helpPath';
  static const String changePassword = 'DriverChangePassword';
  static const String changePasswordPath = '${pathPrefix}security/password';
  static const String fullChangePasswordPath =
      '${AppRoutes.driverModulePath}$changePasswordPath';
  static const String deleteAccount = 'DriverDeleteAccount';
  static const String deleteAccountPath =
      '${pathPrefix}security/delete-account';
  static const String fullDeleteAccountPath =
      '${AppRoutes.driverModulePath}$deleteAccountPath';
}

List<RouteBase> get settingsRoutes => $appRoutes;

@TypedGoRoute<DriverTermsOfServiceRoute>(
  path: SettingsRoutes.fullTermsPath,
  name: SettingsRoutes.terms,
)
class DriverTermsOfServiceRoute extends GoRouteData
    with $DriverTermsOfServiceRoute {
  const DriverTermsOfServiceRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppTermsOfServicePage(
          onBack: () => context.pop(),
          supportEmail: EnvConfig.supportEmail,
        ),
      );
}

@TypedGoRoute<DriverPrivacyPolicyRoute>(
  path: SettingsRoutes.fullPrivacyPath,
  name: SettingsRoutes.privacy,
)
class DriverPrivacyPolicyRoute extends GoRouteData
    with $DriverPrivacyPolicyRoute {
  const DriverPrivacyPolicyRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppPrivacyPolicyPage(
          onBack: () => context.pop(),
          supportEmail: EnvConfig.supportEmail,
        ),
      );
}

@TypedGoRoute<DriverHelpAndSupportRoute>(
  path: SettingsRoutes.fullHelpPath,
  name: SettingsRoutes.help,
)
class DriverHelpAndSupportRoute extends GoRouteData
    with $DriverHelpAndSupportRoute {
  const DriverHelpAndSupportRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppHelpSupportPage(
          onBack: () => context.pop(),
          topics: driverHelpTopics,
          supportEmail: EnvConfig.supportEmail,
          onEmailSupport: (email) =>
              launchUrl(Uri(scheme: 'mailto', path: email)),
        ),
      );
}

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

@TypedGoRoute<DriverDeleteAccountRoute>(
  path: SettingsRoutes.fullDeleteAccountPath,
  name: SettingsRoutes.deleteAccount,
)
class DriverDeleteAccountRoute extends GoRouteData
    with $DriverDeleteAccountRoute {
  const DriverDeleteAccountRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: AppDeleteAccountPage(
        onBack: () => context.pop(),
        onSubmit: (password) => dependencies.settings.accountSecurityRepository
            .deleteAccount(password: password),
        onDeleted: () async {
          await dependencies.logoutCoordinator.logout();
          if (context.mounted) const SignInRoute().go(context);
        },
      ),
    );
  }
}
