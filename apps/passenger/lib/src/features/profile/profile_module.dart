import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:passenger/src/app/dependencies.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/pages/account_page.dart';
import 'package:passenger/src/features/profile/presentation/pages/profile_info_page.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_session_loader.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';

class ProfileModule._() {
  static List<ModularRoute> routes = [
    ChildRoute(
      name: ProfileRoutes.profileInfo,
      ProfileRoutes.profileInfoPath,
      child: (context, GoRouterState state) => BlocProvider<ProfileCubit>.value(
        value: context.dependencies.profile.profileCubit,
        child: const ProfileSessionLoader(child: ProfileInfoPage()),
      ),
      transition: AppTransitions.push.toLeft,
      transitionDuration: AppTransitions.pushDuration,
    ),
  ];

  static List<ModularRoute> shellRoutes = [
    ChildRoute(
      name: ProfileRoutes.account,
      ProfileRoutes.accountPath,
      child: (context, GoRouterState state) => BlocProvider<ProfileCubit>.value(
        value: context.dependencies.profile.profileCubit,
        child: AccountPage(
          onLogout: () =>
              BlocProvider.of<SessionBloc>(context)
                  .add(const SessionLogoutRequested()),
        ),
      ),
      transition: AppTransitions.none,
      transitionDuration: Duration.zero,
    ),
  ];
}
