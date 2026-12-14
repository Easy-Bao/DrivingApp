import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/driver_tab_avatar.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

class const DriverBottomNavigation({
  super.key,
  required this.selectedIndex,
  required this.onDestinationSelected,
  this.pagePosition,
  this.accountCubit,
}) extends StatelessWidget {
  static const animationDuration = AppFloatingTabBar.animationDuration;
  static const height = AppFloatingTabBar.height;

  static const destinations = <AppTabDestination>[
    AppTabDestination(icon: AppIcons.dashboard, label: 'Dashboard'),
    AppTabDestination(icon: AppIcons.activity, label: 'Trips'),
    AppTabDestination(icon: AppIcons.wallet, label: 'Earnings'),
    AppTabDestination(icon: AppIcons.account, label: 'Account'),
  ];

  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final ValueListenable<double>? pagePosition;
  final AccountCubit? accountCubit;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.colorScheme.surface,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: context.colorScheme.outlineVariant),
          ),
        ),
        child: SafeArea(
          top: false,
          child: AppFloatingTabBar(
            bare: true,
            showInteractionFeedback: false,
            selectedIndex: selectedIndex,
            onDestinationSelected: onDestinationSelected,
            pagePosition: pagePosition,
            destinations: destinations,
            iconBuilder: (context, index, destination, color) => _buildTabIcon(
              index: index,
              destination: destination,
              color: color,
              accountCubit: accountCubit,
            ),
            itemKeyPrefix: 'driver-tab-item',
            indicatorKey: 'driver-tab-indicator',
          ),
        ),
      ),
    );
  }
}

class const ShellNavigationRail({
  super.key,
  required this.selectedIndex,
  required this.onDestinationSelected,
  this.accountCubit,
}) extends StatelessWidget {
  final int selectedIndex;
  final ValueChanged<int> onDestinationSelected;
  final AccountCubit? accountCubit;

  @override
  Widget build(BuildContext context) {
    return AppNavigationRail(
      destinations: DriverBottomNavigation.destinations,
      selectedIndex: selectedIndex,
      onDestinationSelected: onDestinationSelected,
      iconBuilder: (context, index, destination, color) => _buildTabIcon(
        index: index,
        destination: destination,
        color: color,
        accountCubit: accountCubit,
      ),
    );
  }
}

Widget _buildTabIcon({
  required int index,
  required AppTabDestination destination,
  required Color color,
  required AccountCubit? accountCubit,
}) {
  if (index == DriverBottomNavigation.destinations.length - 1 &&
      accountCubit != null) {
    return DriverTabAvatar(
      accountCubit: accountCubit,
      color: color,
      fallbackIcon: destination.icon,
    );
  }
  return AppIcon(destination.icon, size: AppSize.navigationIcon, color: color);
}
