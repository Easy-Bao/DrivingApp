import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/app/navigation/driver_bottom_navigation.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class const TabBranchContainer({
  super.key,
  required this.navigationShell,
  required this.children,
  required this.onNavigationSettled,
  required this.onPagePositionChanged,
}) extends StatelessWidget {
  final StatefulNavigationShell navigationShell;
  final List<Widget> children;
  final ValueChanged<int> onNavigationSettled;
  final ValueChanged<double> onPagePositionChanged;

  @override
  Widget build(BuildContext context) => AppTabBranchContainer(
    currentIndex: navigationShell.currentIndex,
    onBranchChanged: (index) => navigationShell.goBranch(index),
    onNavigationSettled: onNavigationSettled,
    onPagePositionChanged: onPagePositionChanged,
    backgroundColor: context.canvasColor,
    pageViewKey: 'driver-tab-page-view',
    children: children,
  );
}

class const ShellLayout({
  super.key,
  required this.navigationShell,
  required this.navigationCoordinator,
  this.accountCubit,
}) extends StatefulWidget {
  final StatefulNavigationShell navigationShell;
  final TabNavigationCoordinator navigationCoordinator;
  final AccountCubit? accountCubit;

  @override
  State<ShellLayout> createState() => _ShellLayoutState();
}

class _ShellLayoutState extends State<ShellLayout> {
  @override
  void initState() {
    super.initState();
    widget.navigationCoordinator.initialize(
      widget.navigationShell.currentIndex,
    );
    widget.navigationCoordinator.addListener(_onNavigationChanged);
    final accountCubit = widget.accountCubit;
    if (accountCubit != null && accountCubit.state.account.isEmpty) {
      unawaited(accountCubit.load());
    }
  }

  @override
  void dispose() {
    widget.navigationCoordinator.removeListener(_onNavigationChanged);
    super.dispose();
  }

  void _onNavigationChanged() {
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final selectedIndex = widget.navigationCoordinator.selectedIndex;
    final isWide = MediaQuery.sizeOf(context).width >= AppLayout.wideBreakpoint;

    return PopScope(
      canPop: widget.navigationCoordinator.canPop,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final previousIndex = widget.navigationCoordinator
            .goBackToPreviousTab();
        widget.navigationShell.goBranch(previousIndex);
      },
      child: Scaffold(
        extendBody: false,
        body: isWide
            ? Row(
                children: [
                  ShellNavigationRail(
                    selectedIndex: selectedIndex,
                    onDestinationSelected: _onItemTapped,
                    accountCubit: widget.accountCubit,
                  ),
                  const VerticalDivider(width: 1),
                  Expanded(child: widget.navigationShell),
                ],
              )
            : widget.navigationShell,
        bottomNavigationBar: isWide
            ? null
            : DriverBottomNavigation(
                selectedIndex: selectedIndex,
                onDestinationSelected: _onItemTapped,
                pagePosition: widget.navigationCoordinator.pagePosition,
                accountCubit: widget.accountCubit,
              ),
      ),
    );
  }

  void _onItemTapped(int index) {
    if (widget.navigationCoordinator.selectedIndex == index) return;
    widget.navigationCoordinator.commit(index);
    widget.navigationShell.goBranch(index);
  }
}
