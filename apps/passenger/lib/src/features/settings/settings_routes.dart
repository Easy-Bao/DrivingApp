import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/core/config/env_config.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/settings/presentation/passenger_help_topics.dart';
import 'package:shared_pages/shared_pages.dart';
import 'package:url_launcher/url_launcher.dart';

part 'settings_routes.g.dart';

abstract final class SettingsRoutes {
  static const String terms = 'TermsOfService';
  static const String termsPath = 'settings/terms';
  static const String fullTermsPath =
      '${AppRoutes.passengerModulePath}$termsPath';
  static const String privacy = 'PrivacyPolicy';
  static const String privacyPath = 'settings/privacy';
  static const String fullPrivacyPath =
      '${AppRoutes.passengerModulePath}$privacyPath';
  static const String help = 'HelpAndSupport';
  static const String helpPath = 'settings/help';
  static const String fullHelpPath =
      '${AppRoutes.passengerModulePath}$helpPath';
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

@TypedGoRoute<TermsOfServiceRoute>(
  path: SettingsRoutes.fullTermsPath,
  name: SettingsRoutes.terms,
)
class TermsOfServiceRoute extends GoRouteData with $TermsOfServiceRoute {
  const TermsOfServiceRoute();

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

@TypedGoRoute<PrivacyPolicyRoute>(
  path: SettingsRoutes.fullPrivacyPath,
  name: SettingsRoutes.privacy,
)
class PrivacyPolicyRoute extends GoRouteData with $PrivacyPolicyRoute {
  const PrivacyPolicyRoute();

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

@TypedGoRoute<HelpAndSupportRoute>(
  path: SettingsRoutes.fullHelpPath,
  name: SettingsRoutes.help,
)
class HelpAndSupportRoute extends GoRouteData with $HelpAndSupportRoute {
  const HelpAndSupportRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: AppHelpSupportPage(
          onBack: () => context.pop(),
          topics: passengerHelpTopics,
          supportEmail: EnvConfig.supportEmail,
          onEmailSupport: (email) =>
              launchUrl(Uri(scheme: 'mailto', path: email)),
        ),
      );
}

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
