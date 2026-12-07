import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/dependencies.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/pages/account_page.dart';
import 'package:driver/src/features/profile/presentation/pages/document_upload_page.dart';
import 'package:driver/src/features/profile/presentation/pages/personal_details_page.dart';
import 'package:driver/src/features/profile/presentation/pages/vehicle_information_page.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';

class ProfileModule._() {
  static List<ModularRoute> routes = [
    ChildRoute(
      name: ProfileRoutes.personalDetails,
      ProfileRoutes.personalDetailsPath,
      child: (context, GoRouterState state) {
        final cubit = context.dependencies.profile.accountCubit;
        unawaited(cubit.load());
        return BlocProvider<AccountCubit>.value(
          value: cubit,
          child: const PersonalDetailsPage(),
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: ProfileRoutes.vehicleInformation,
      ProfileRoutes.vehicleInformationPath,
      child: (context, GoRouterState state) {
        final cubit = context.dependencies.profile.accountCubit;
        unawaited(cubit.load());
        return BlocProvider<AccountCubit>.value(
          value: cubit,
          child: const VehicleInformationPage(),
        );
      },
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
    ChildRoute(
      name: ProfileRoutes.documents,
      ProfileRoutes.documentsPath,
      child: (context, GoRouterState state) => BlocProvider(
        create: (_) => context.dependencies.profile.createDocumentUploadCubit(),
        child: const DocumentUploadPage(),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];

  static List<ModularRoute> accountShellRoutes = [
    ChildRoute(
      name: ProfileRoutes.account,
      ProfileRoutes.accountPath,
      child: (context, GoRouterState state) {
        final dependencies = context.dependencies;
        final cubit = dependencies.profile.accountCubit;
        unawaited(cubit.load());
        return BlocProvider<AccountCubit>.value(
          value: cubit,
          child: AccountPage(onLogout: dependencies.logoutCoordinator.logout),
        );
      },
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
