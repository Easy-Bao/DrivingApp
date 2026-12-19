import 'dart:async';

import 'package:design_system/design_system.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/profile_display.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:passenger/src/features/profile/profile_routes.dart';
import 'package:passenger/src/features/saved_places/saved_places_routes.dart';
import 'package:passenger/src/features/settings/settings_routes.dart';
import 'package:skeletonizer/skeletonizer.dart';

class AccountPage extends StatelessWidget {
  const AccountPage({super.key, this.onLogout});

  final VoidCallback? onLogout;

  @override
  Widget build(BuildContext context) {
    final isAuthenticated = context.select<SessionBloc, bool>(
      (bloc) => bloc.state.isAuthenticated,
    );
    final sessionName = context.select<SessionBloc, String>(
      (bloc) => switch (bloc.state) {
        AuthenticatedSession(:final passengerName) => passengerName,
        _ => '',
      },
    );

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
                return SingleChildScrollView(
                  key: const ValueKey<String>('passenger-account-scroll'),
                  physics: const ClampingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.sm,
                    horizontalPadding,
                    AppFloatingTabBar.height + 10,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const AppPageHeader(title: 'Account'),
                      const SizedBox(height: AppSpacing.xxl),
                      BlocBuilder<ProfileCubit, ProfileState>(
                        builder: (context, state) {
                          final visibleState = isAuthenticated
                              ? state
                              : const ProfileState();
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              if (visibleState.isInitialLoading)
                                const ExcludeSemantics(
                                  child: Skeletonizer(
                                    key: ValueKey<String>(
                                      'passenger-account-profile-loading',
                                    ),
                                    child: _AccountProfileCard(
                                      state: _loadingProfile,
                                      sessionName: '',
                                      onTap: null,
                                    ),
                                  ),
                                )
                              else
                                _AccountProfileCard(
                                  state: visibleState,
                                  sessionName: sessionName,
                                  onTap: isAuthenticated
                                      ? () => unawaited(
                                          const ProfileInfoRoute().push<void>(
                                            context,
                                          ),
                                        )
                                      : null,
                                ),
                              if (isAuthenticated)
                                if (visibleState.errorMessage
                                    case final errorMessage?) ...[
                                  const SizedBox(height: AppSpacing.lg),
                                  AppErrorBanner(
                                    message: errorMessage,
                                    onRetry: () => unawaited(
                                      BlocProvider.of<ProfileCubit>(context)
                                          .loadProfile(),
                                    ),
                                  ),
                                ],
                            ],
                          );
                        },
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      AppSettingsNavigationTile(
                        icon: AppIcons.pin,
                        title: 'Saved places',
                        subtitle: 'Home, work, and favorite destinations',
                        onTap: () => unawaited(
                          const SavedPlacesRoute().push<void>(context),
                        ),
                      ),
                      if (isAuthenticated) ...[
                        const SizedBox(height: AppSpacing.xxl),
                        AppSettingsSection(
                          label: 'Security',
                          children: [
                            AppSettingsNavigationTile(
                              icon: AppIcons.lock,
                              title: 'Change password',
                              subtitle: 'Other devices will be signed out',
                              onTap: () => unawaited(
                                const ChangePasswordRoute().push<void>(context),
                              ),
                            ),
                            AppSettingsNavigationTile(
                              icon: AppIcons.accountOff,
                              title: 'Delete account',
                              subtitle: 'Remove your account and details',
                              onTap: () => unawaited(
                                const DeleteAccountRoute().push<void>(context),
                              ),
                            ),
                          ],
                        ),
                      ],
                      const SizedBox(height: AppSpacing.xxl),
                      AppSettingsSection(
                        label: 'Help and legal',
                        children: [
                          AppSettingsNavigationTile(
                            icon: AppIcons.lifeBuoy,
                            title: 'Help and support',
                            subtitle: 'Common questions and contact',
                            onTap: () => unawaited(
                              const HelpAndSupportRoute().push<void>(context),
                            ),
                          ),
                          AppSettingsNavigationTile(
                            icon: AppIcons.fileText,
                            title: 'Terms of Service',
                            subtitle: 'Rules for using EasyRide',
                            onTap: () => unawaited(
                              const TermsOfServiceRoute().push<void>(context),
                            ),
                          ),
                          AppSettingsNavigationTile(
                            icon: AppIcons.shield,
                            title: 'Privacy Policy',
                            subtitle: 'What is collected and why',
                            onTap: () => unawaited(
                              const PrivacyPolicyRoute().push<void>(context),
                            ),
                          ),
                        ],
                      ),
                      if (onLogout != null && isAuthenticated) ...[
                        const SizedBox(height: AppSpacing.xxxl),
                        _buildLogoutButton(context),
                      ],
                    ],
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _confirmLogout(BuildContext context) async {
    final onLogout = this.onLogout;
    if (onLogout == null) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Log out?',
      message: 'You will need to sign in again to book rides or view your trip history.',
      confirmLabel: 'Log out',
      cancelLabel: 'Cancel',
      tone: AppConfirmDialogTone.destructive,
      isDestructive: true,
    );
    if (confirmed) {
      onLogout();
    }
  }

  Widget _buildLogoutButton(BuildContext context) {
    final colorScheme = context.colorScheme;
    return OutlinedButton(
      key: const ValueKey<String>('passenger-account-logout'),
      onPressed: () => unawaited(_confirmLogout(context)),
      style:
          OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(AppSize.controlHeight),
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.lg,
              vertical: AppSpacing.md,
            ),
            foregroundColor: colorScheme.error,
            backgroundColor: Colors.transparent,
            side: BorderSide(color: colorScheme.outlineVariant),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.lg),
            ),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
          ).copyWith(
            overlayColor: AppQuietInteraction.focusOverlay(colorScheme.error),
          ),
      child: const Text('Log out', textAlign: TextAlign.center),
    );
  }
}

const _loadingProfile = ProfileState(
  name: 'Passenger Name',
  phone: '09170000000',
);

class _AccountProfileCard extends StatelessWidget {
  const _AccountProfileCard({
    required this.state,
    required this.sessionName,
    required this.onTap,
  });

  final ProfileState state;
  final String sessionName;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final resolvedName = resolveProfileName(
      name: state.name,
      email: state.email,
      sessionName: sessionName,
    );
    final displayName = resolvedName.isEmpty ? 'Passenger' : resolvedName;
    final phone = formatProfilePhone(state.phone);
    final contact = phone.isNotEmpty ? phone : state.email.trim();
    final onTap = this.onTap;

    final content = Padding(
      padding: const EdgeInsets.all(AppSpacing.lg),
      child: Row(
        children: [
          ProfileAvatar(
            initials: profileInitials(resolvedName),
            imagePath: state.avatarPath,
            image: state.avatar,
            size: 60,
          ),
          const SizedBox(width: AppSpacing.lg),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  displayName,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: textStyles.titleLarge?.copyWith(
                    fontWeight: FontWeight.w600,
                    letterSpacing: -0.3,
                    color: colorScheme.onSurface,
                  ),
                ),
                if (contact.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Text(
                    contact,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: textStyles.bodyMedium?.tabular.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
                if (onTap != null) ...[
                  const SizedBox(height: AppSpacing.sm),
                  Text(
                    'Personal details',
                    style: textStyles.labelLarge?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: colorScheme.primary,
                    ),
                  ),
                ],
              ],
            ),
          ),
          if (onTap != null) ...[
            const SizedBox(width: AppSpacing.sm),
            AppIcon(
              AppIcons.chevronRight,
              size: 18,
              color: colorScheme.onSurfaceVariant,
            ),
          ],
        ],
      ),
    );

    return Semantics(
      key: const ValueKey<String>('passenger-profile-summary'),
      button: onTap != null,
      label: [
        displayName,
        if (contact.isNotEmpty) contact,
        if (onTap != null) 'Personal details',
      ].join(', '),
      excludeSemantics: true,
      child: AppPressable(
        enabled: onTap != null,
        child: AppSurfaceCard(
          color: colorScheme.surfaceContainerLowest,
          padding: EdgeInsets.zero,
          child: onTap == null
              ? content
              : InkWell(
                  key: const ValueKey<String>('passenger-account-profile'),
                  onTap: onTap,
                  enableFeedback: false,
                  splashFactory: NoSplash.splashFactory,
                  overlayColor: AppQuietInteraction.focusOverlay(
                    colorScheme.primary,
                  ),
                  child: content,
                ),
        ),
      ),
    );
  }
}
