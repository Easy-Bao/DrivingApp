import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/app/navigation/app_routes.dart';
import 'package:driver/src/app/navigation/shell_routes.dart';
import 'package:driver/src/core/privacy/protected_screen.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/dashboard/dashboard_routes.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/verification/driver_verification_cubit.dart';
import 'package:driver/src/features/profile/presentation/pages/account_page.dart';
import 'package:driver/src/features/profile/presentation/pages/document_upload_page.dart';
import 'package:driver/src/features/profile/presentation/pages/personal_details_page.dart';
import 'package:driver/src/features/profile/presentation/pages/vehicle_information_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

part 'profile_routes.g.dart';

abstract final class ProfileRoutes {
  static const String account = 'Account';
  static const String accountPath = 'account';
  static const String fullAccountPath =
      '${AppRoutes.driverModulePath}$accountPath';
  static const String personalDetails = 'DriverPersonalDetails';
  static const String personalDetailsPath = 'account/personal-details';
  static const String fullPersonalDetailsPath =
      '${AppRoutes.driverModulePath}$personalDetailsPath';
  static const String vehicleInformation = 'DriverVehicleInformation';
  static const String vehicleInformationPath = 'account/vehicle-information';
  static const String fullVehicleInformationPath =
      '${AppRoutes.driverModulePath}$vehicleInformationPath';
  static const String documents = 'DriverDocuments';
  static const String documentsPath = 'account/documents';
  static const String fullDocumentsPath =
      '${AppRoutes.driverModulePath}$documentsPath';
  static const String verification = 'DriverVerification';
  static const String verificationPath = 'verification';
  static const String fullVerificationPath =
      '${AppRoutes.driverModulePath}$verificationPath';
}

List<RouteBase> get profileRoutes => $appRoutes;

class AccountRoute extends GoRouteData with $AccountRoute {
  const AccountRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final cubit = dependencies.profile.accountCubit;
    unawaited(cubit.load());
    return AppTransitionPage<void>.none(
      key: state.pageKey,
      name: state.name,
      child: BlocProvider<AccountCubit>.value(
        value: cubit,
        child: AccountPage(onLogout: dependencies.logoutCoordinator.logout),
      ),
    );
  }
}

@TypedGoRoute<DriverPersonalDetailsRoute>(
  path: ProfileRoutes.fullPersonalDetailsPath,
  name: ProfileRoutes.personalDetails,
)
class DriverPersonalDetailsRoute extends GoRouteData
    with $DriverPersonalDetailsRoute {
  const DriverPersonalDetailsRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final cubit = context.dependencies.profile.accountCubit;
    unawaited(cubit.load());
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: BlocProvider<AccountCubit>.value(
        value: cubit,
        child: const PersonalDetailsPage(),
      ),
    );
  }
}

@TypedGoRoute<DriverVehicleInformationRoute>(
  path: ProfileRoutes.fullVehicleInformationPath,
  name: ProfileRoutes.vehicleInformation,
)
class DriverVehicleInformationRoute extends GoRouteData
    with $DriverVehicleInformationRoute {
  const DriverVehicleInformationRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final profile = context.dependencies.profile;
    final cubit = profile.accountCubit;
    final verificationCubit = profile.verificationCubit;
    unawaited(cubit.load());
    unawaited(verificationCubit.load());
    return AppTransitionPage<void>.push(
      key: state.pageKey,
      name: state.name,
      child: BlocProvider<AccountCubit>.value(
        value: cubit,
        child: BlocProvider(
          create: (_) {
            final photoCubit = profile.createVehiclePhotoCubit();
            unawaited(photoCubit.load());
            return photoCubit;
          },
          child: BlocBuilder<DriverVerificationCubit, DriverVerification>(
            bloc: verificationCubit,
            builder: (context, verification) => VehicleInformationPage(
              verification: verification,
              onVehicleChanged: () {
                unawaited(verificationCubit.load());
                const DriverDocumentsRoute().pushReplacement(context);
              },
              onAddPhoto: () async {
                await const DriverDocumentsRoute(
                  open: DriverDocumentType.vehiclePhoto,
                ).push<void>(context);
                if (!context.mounted) return;
                await BlocProvider.of<VehiclePhotoCubit>(context).load();
              },
            ),
          ),
        ),
      ),
    );
  }
}

@TypedGoRoute<DriverDocumentsRoute>(
  path: ProfileRoutes.fullDocumentsPath,
  name: ProfileRoutes.documents,
)
class DriverDocumentsRoute extends GoRouteData with $DriverDocumentsRoute {
  const DriverDocumentsRoute({this.open});

  final DriverDocumentType? open;

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider(
          create: (_) =>
              context.dependencies.profile.createDocumentUploadCubit(),
          child: ProtectedScreen(child: DocumentUploadPage(initialType: open)),
        ),
      );
}

@TypedGoRoute<DriverVerificationRoute>(
  path: ProfileRoutes.fullVerificationPath,
  name: ProfileRoutes.verification,
)
class DriverVerificationRoute extends GoRouteData
    with $DriverVerificationRoute {
  const DriverVerificationRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) {
    final dependencies = context.dependencies;
    final verification = dependencies.profile.verificationCubit;
    return AppTransitionPage<void>.none(
      key: state.pageKey,
      name: state.name,
      child: BlocProvider(
        create: (_) => dependencies.profile.createDocumentUploadCubit(),
        child: ProtectedScreen(
          child: Builder(
            builder: (context) => DocumentUploadPage(
              onSignOut: () async {
                await dependencies.logoutCoordinator.logout();
                if (context.mounted) const SignInRoute().go(context);
              },
              onContinue: () {
                verification.documentsSubmitted();
                unawaited(verification.load());
                const DashboardRoute().go(context);
              },
            ),
          ),
        ),
      ),
    );
  }
}
