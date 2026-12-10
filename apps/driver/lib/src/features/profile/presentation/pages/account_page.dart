import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/auth/auth_routes.dart';
import 'package:driver/src/features/notifications/notifications_routes.dart';
import 'package:driver/src/features/performance/performance_routes.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/widgets/account_profile_header.dart';
import 'package:driver/src/features/profile/profile_routes.dart';
import 'package:driver/src/features/settings/settings_routes.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_lucide/flutter_lucide.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const AccountPage({super.key, required this.onLogout})
    extends StatefulWidget {
  final Future<void> Function() onLogout;

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  static const _loadingAccount = AccountSnapshot(
    name: 'Driver Name',
    phone: '+63 917 000 0000',
  );

  bool _isLoggingOut = false;

  static void _noop() {}

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: AppLayout.pageMaxWidth),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth < 360
                    ? AppLayout.pagePadding
                    : AppLayout.pagePaddingWide;
                return BlocBuilder<AccountCubit, AccountState>(
                  builder: (context, state) {
                    final showProfileSkeleton =
                        state.isLoading && state.account.isEmpty;
                    return RefreshIndicator(
                      color: context.colorScheme.onSurface,
                      onRefresh: () =>
                          BlocProvider.of<AccountCubit>(context).load(),
                      child: SingleChildScrollView(
                        key: const ValueKey<String>('driver-account-scroll'),
                        physics: const AlwaysScrollableScrollPhysics(
                          parent: ClampingScrollPhysics(),
                        ),
                        padding: EdgeInsets.fromLTRB(
                          horizontalPadding,
                          AppSpacing.sm,
                          horizontalPadding,
                          AppSpacing.xxxl,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            const AppPageHeader(title: 'Account'),
                            const SizedBox(height: AppSpacing.xxl),
                            if (showProfileSkeleton)
                              const ExcludeSemantics(
                                child: Skeletonizer(
                                  key: ValueKey<String>(
                                    'driver-account-profile-loading',
                                  ),
                                  child: AccountProfileHeader(
                                    account: _loadingAccount,
                                    onTap: _noop,
                                  ),
                                ),
                              )
                            else
                              AccountProfileHeader(
                                account: state.account,
                                onTap: () => unawaited(
                                  const DriverPersonalDetailsRoute().push<void>(
                                    context,
                                  ),
                                ),
                              ),
                            AnimatedSize(
                              duration: AppMotion.resolveDuration(
                                context,
                                AppMotion.fast,
                              ),
                              curve: AppMotion.easeOut,
                              alignment: Alignment.topCenter,
                              child: state.errorMessage != null
                                  ? Padding(
                                      padding: const EdgeInsets.only(
                                        top: AppSpacing.lg,
                                      ),
                                      child: AppErrorBanner(
                                        message: state.errorMessage!,
                                        onRetry: () => unawaited(
                                          BlocProvider.of<AccountCubit>(context)
                                              .load(),
                                        ),
                                        onDismiss: () =>
                                            BlocProvider.of<AccountCubit>(
                                              context,
                                            ).dismissError(),
                                      ),
                                    )
                                  : const SizedBox.shrink(),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            Divider(
                              height: 1,
                              thickness: 1,
                              color: context.colorScheme.outlineVariant
                                  .withValues(alpha: 0.7),
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            AppSettingsSection(
                              label: 'Driver details',
                              children: [
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.car_front,
                                  title: 'Vehicle information',
                                  subtitle: _vehicleSummary(state.account),
                                  onTap: () => unawaited(
                                    _openVehicleInformation(context),
                                  ),
                                ),
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.file_check,
                                  title: 'Documents',
                                  subtitle:
                                      'License, registration, insurance, ID',
                                  onTap: () => unawaited(
                                    const DriverDocumentsRoute().push<void>(
                                      context,
                                    ),
                                  ),
                                ),
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.trending_up,
                                  title: 'Performance',
                                  subtitle: 'Ratings, trips, and earnings',
                                  onTap: () => unawaited(
                                    const DriverPerformanceRoute().push<void>(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            AppSettingsSection(
                              label: 'Updates',
                              children: [
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.bell,
                                  title: 'Notifications',
                                  subtitle:
                                      'Document reviews and account updates',
                                  onTap: () => unawaited(
                                    const DriverNotificationsRoute().push<void>(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            AppSettingsSection(
                              label: 'Security',
                              children: [
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.lock,
                                  title: 'Change password',
                                  subtitle: 'Other devices will be signed out',
                                  onTap: () => unawaited(
                                    const DriverChangePasswordRoute()
                                        .push<void>(context),
                                  ),
                                ),
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.user_x,
                                  title: 'Delete account',
                                  subtitle: 'Remove your account and details',
                                  onTap: () => unawaited(
                                    const DriverDeleteAccountRoute().push<void>(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxl),
                            AppSettingsSection(
                              label: 'Help and legal',
                              children: [
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.life_buoy,
                                  title: 'Help and support',
                                  subtitle: 'Common questions and contact',
                                  onTap: () => unawaited(
                                    const DriverHelpAndSupportRoute()
                                        .push<void>(context),
                                  ),
                                ),
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.file_text,
                                  title: 'Terms of Service',
                                  subtitle: 'Rules for using EasyRide',
                                  onTap: () => unawaited(
                                    const DriverTermsOfServiceRoute()
                                        .push<void>(context),
                                  ),
                                ),
                                AppSettingsNavigationTile(
                                  icon: LucideIcons.shield,
                                  title: 'Privacy Policy',
                                  subtitle: 'What is collected and why',
                                  onTap: () => unawaited(
                                    const DriverPrivacyPolicyRoute().push<void>(
                                      context,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: AppSpacing.xxxl),
                            _buildLogoutButton(context),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _openVehicleInformation(BuildContext context) async {
    final accountCubit = BlocProvider.of<AccountCubit>(context);
    final updated = await const DriverVehicleInformationRoute().push<bool>(
      context,
    );
    if (!context.mounted) return;
    if (updated == true) return;
    unawaited(accountCubit.load());
  }

  String _vehicleSummary(AccountSnapshot account) {
    final vehicle = account.vehicleType.trim();
    final plate = account.plateNumber.trim();
    if (vehicle.isEmpty && plate.isEmpty) {
      return 'No registered vehicle information';
    }
    if (vehicle.isEmpty) return 'Plate number $plate';
    if (plate.isEmpty) return vehicle;
    return '$vehicle · Plate $plate';
  }

  Widget _buildLogoutButton(BuildContext context) {
    final colorScheme = context.colorScheme;
    final buttonStyle =
        AppQuietInteraction.outlinedButtonStyle(
          context,
          foregroundColor: colorScheme.error,
        ).copyWith(
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
          side: WidgetStatePropertyAll(
            BorderSide(color: colorScheme.outlineVariant),
          ),
        );

    return SizedBox(
      key: const ValueKey<String>('driver-account-logout'),
      width: double.infinity,
      child: _isLoggingOut
          ? OutlinedButton(
              onPressed: null,
              style: buttonStyle,
              child: SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: colorScheme.error,
                ),
              ),
            )
          : OutlinedButton(
              onPressed: () => _handleLogout(context),
              style: buttonStyle,
              child: const Text('Log out', textAlign: TextAlign.center),
            ),
    );
  }

  Future<void> _handleLogout(BuildContext context) async {
    if (_isLoggingOut) return;
    final confirmed = await _confirmLogout(context);
    if (!confirmed || !mounted || !context.mounted) return;
    setState(() => _isLoggingOut = true);

    try {
      await widget.onLogout();
      if (context.mounted) const SignInRoute().go(context);
    } catch (error) {
      debugPrint('Unable to log out driver: $error');
      if (!mounted) return;
      setState(() => _isLoggingOut = false);
      if (context.mounted) {
        AppSnackBar.show(
          context,
          'Unable to log out. Try again.',
          isError: true,
        );
      }
    }
  }

  Future<bool> _confirmLogout(BuildContext context) {
    return showAppConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again before going online or accepting trips.',
      confirmLabel: 'Log out',
      cancelLabel: 'Cancel',
      tone: AppConfirmDialogTone.destructive,
      isDestructive: true,
    );
  }
}
