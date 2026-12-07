import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/app/navigation/app_routes.dart';
import 'package:passenger/src/app/navigation/shell_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/pages/account_page.dart';
import 'package:passenger/src/features/profile/presentation/pages/profile_info_page.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_session_loader.dart';

part 'profile_routes.g.dart';

abstract final class ProfileRoutes {
  static const String avatarHeroTag = 'passenger-profile-avatar-hero';
  static const String account = 'Account';
  static const String accountPath = 'account';
  static const String fullAccountPath =
      '${AppRoutes.passengerModulePath}$accountPath';
  static const String profileInfo = 'ProfileInfo';
  static const String profileInfoPath = 'account/profile-info';
  static const String fullProfileInfoPath =
      '${AppRoutes.passengerModulePath}$profileInfoPath';
}

List<RouteBase> get profileRoutes => $appRoutes;

@TypedGoRoute<ProfileInfoRoute>(
  path: ProfileRoutes.fullProfileInfoPath,
  name: ProfileRoutes.profileInfo,
)
class ProfileInfoRoute extends GoRouteData with $ProfileInfoRoute {
  const ProfileInfoRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.push(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider<ProfileCubit>.value(
          value: context.dependencies.profile.profileCubit,
          child: const ProfileSessionLoader(child: ProfileInfoPage()),
        ),
      );
}

class AccountRoute extends GoRouteData with $AccountRoute {
  const AccountRoute();

  @override
  Page<void> buildPage(BuildContext context, GoRouterState state) =>
      AppTransitionPage<void>.none(
        key: state.pageKey,
        name: state.name,
        child: BlocProvider<ProfileCubit>.value(
          value: context.dependencies.profile.profileCubit,
          child: AccountPage(
            onLogout: () =>
                BlocProvider.of<SessionBloc>(context)
                    .add(const SessionLogoutRequested()),
          ),
        ),
      );
}
