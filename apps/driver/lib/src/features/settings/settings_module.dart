import 'package:design_system/design_system.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/core/config/env_config.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/auth/domain/services/logout_coordinator.dart';
import 'package:driver/src/features/settings/data/account_security_repository.dart';
import 'package:driver/src/features/settings/presentation/driver_help_topics.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:foundation/foundation.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_pages/shared_pages.dart';
import 'package:url_launcher/url_launcher.dart';

class SettingsModule._() {
  static void binds(Injector i) {
    i.addLazySingleton<AccountSecurityRepository>(
      (i) => AccountSecurityRepository(
        client: AccountSecurityClient(i.get<Dio>()),
        sessionStore: i.get<SessionStore>(),
      ),
    );
  }

  static List<ModularRoute> routes = [
    _push(
      SettingsRoutes.terms,
      SettingsRoutes.termsPath,
      (context) => AppTermsOfServicePage(
        onBack: () => context.pop(),
        supportEmail: EnvConfig.supportEmail,
      ),
    ),
    _push(
      SettingsRoutes.privacy,
      SettingsRoutes.privacyPath,
      (context) => AppPrivacyPolicyPage(
        onBack: () => context.pop(),
        supportEmail: EnvConfig.supportEmail,
      ),
    ),
    _push(
      SettingsRoutes.help,
      SettingsRoutes.helpPath,
      (context) => AppHelpSupportPage(
        onBack: () => context.pop(),
        topics: driverHelpTopics,
        supportEmail: EnvConfig.supportEmail,
        onEmailSupport: (email) =>
            launchUrl(Uri(scheme: 'mailto', path: email)),
      ),
    ),
    _push(
      SettingsRoutes.changePassword,
      SettingsRoutes.changePasswordPath,
      (context) => AppChangePasswordPage(
        onBack: () => context.pop(),
        onSubmit: (currentPassword, newPassword) =>
            Modular.get<AccountSecurityRepository>().changePassword(
              currentPassword: currentPassword,
              newPassword: newPassword,
            ),
        onChanged: () => context.pop(),
      ),
    ),
    _push(
      SettingsRoutes.deleteAccount,
      SettingsRoutes.deleteAccountPath,
      (context) => AppDeleteAccountPage(
        onBack: () => context.pop(),
        onSubmit: (password) => Modular.get<AccountSecurityRepository>()
            .deleteAccount(password: password),
        onDeleted: () async {
          // The account is gone; stop location sharing and clear this device.
          await Modular.get<LogoutCoordinator>().logout();
          if (context.mounted) context.goNamed(AuthRoutes.signin);
        },
      ),
    ),
  ];

  static ChildRoute _push(
    String name,
    String path,
    Widget Function(BuildContext context) page,
  ) => ChildRoute(
    name: name,
    path,
    child: (context, GoRouterState state) => page(context),
    transition: AppTransitions.push.toLeft,
    transitionDuration: AppTransitions.pushDuration,
  );
}
