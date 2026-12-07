import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_cubit.dart';
import 'package:passenger/src/features/inbox/presentation/bloc/inbox_state.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_tab_avatar.dart';

class const FloatingTabBar({
  super.key,
  required this.selectedIndex,
  required this.onDestinationSelected,
  required this.inboxCubit,
  this.profileCubit,
  this.pagePosition,
  this.activeRideBanner,
}) extends StatelessWidget {
  static const animationDuration = AppFloatingTabBar.animationDuration;
  static const height = AppFloatingTabBar.height;

  static const destinations = <AppTabDestination>[
    AppTabDestination(icon: LucideIcons.house, label: 'Home'),
    AppTabDestination(icon: LucideIcons.history, label: 'Activity'),
    AppTabDestination(icon: LucideIcons.mail, label: 'Inbox'),
    AppTabDestination(icon: LucideIcons.user, label: 'Me'),
  ];

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final InboxCubit inboxCubit;
  final ProfileCubit? profileCubit;
  final ValueListenable<double>? pagePosition;
  final Widget? activeRideBanner;

  @override
  Widget build(BuildContext context) {
    return AppFloatingTabBar(
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      pagePosition: pagePosition,
      destinations: destinations,
      itemKeyPrefix: 'passenger-floating-tab-item',
      indicatorKey: 'passenger-floating-tab-indicator',
      iconBuilder: (context, index, destination, color) => _buildTabIcon(
        index: index,
        destination: destination,
        color: color,
        inboxCubit: inboxCubit,
        profileCubit: profileCubit,
      ),
      showInteractionFeedback: false,
      header: activeRideBanner,
    );
  }
}

class const ShellNavigationRail({
  super.key,
  required this.selectedIndex,
  required this.onDestinationSelected,
  required this.inboxCubit,
  this.profileCubit,
}) extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final InboxCubit inboxCubit;
  final ProfileCubit? profileCubit;

  @override
  Widget build(BuildContext context) {
    return AppNavigationRail(
      destinations: FloatingTabBar.destinations,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      iconBuilder: (context, index, destination, color) => _buildTabIcon(
        index: index,
        destination: destination,
        color: color,
        inboxCubit: inboxCubit,
        profileCubit: profileCubit,
      ),
    );
  }
}

Widget _buildTabIcon({
  required int index,
  required AppTabDestination destination,
  required Color color,
  required InboxCubit inboxCubit,
  required ProfileCubit? profileCubit,
}) {
  if (index == 2) return _InboxTabIcon(color: color, inboxCubit: inboxCubit);
  if (index == 3 && profileCubit != null) {
    return ProfileTabAvatar(
      profileCubit: profileCubit,
      color: color,
      fallbackIcon: destination.icon,
    );
  }
  return Icon(destination.icon, size: AppSize.navigationIcon, color: color);
}

class const _InboxTabIcon({required this.color, required this.inboxCubit})
    extends StatelessWidget {
  final Color color;
  final InboxCubit inboxCubit;

  @override
  Widget build(BuildContext context) {
    return BlocSelector<InboxCubit, InboxState, int>(
      bloc: inboxCubit,
      selector: (state) => state is InboxLoadedState
          ? state.notifications
                .where((notification) => !notification.isRead)
                .length
          : 0,
      builder: (context, unreadCount) {
        return SizedBox(
          width: 26,
          height: 22,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Icon(
                LucideIcons.mail,
                size: AppSize.navigationIcon,
                color: color,
              ),
              if (unreadCount > 0)
                Positioned(
                  top: -8,
                  right: -5,
                  child: Container(
                    constraints: const BoxConstraints(minWidth: 16),
                    height: 16,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppSpacing.xs,
                    ),
                    decoration: BoxDecoration(
                      color: context.colorScheme.error,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      unreadCount > 99 ? '99+' : '$unreadCount',
                      style: context.textStyles.labelSmall?.tabular.copyWith(
                        color: context.colorScheme.onError,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
