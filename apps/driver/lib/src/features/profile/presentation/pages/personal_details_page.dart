import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/widgets/driver_avatar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const PersonalDetailsPage({super.key, this.onBack})
    extends StatelessWidget {
  static const _loadingAccount = AccountSnapshot(
    name: 'Driver Name',
    phone: '+63 917 000 0000',
    email: 'driver@example.com',
  );

  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return AppSecondaryPage(
      title: 'Personal details',
      onBack: onBack ?? () => context.pop(),
      maxWidth: AppLayout.pageMaxWidth,
      child: BlocBuilder<AccountCubit, AccountState>(
        builder: (context, state) {
          final account = state.account;
          final colorScheme = context.colorScheme;
          const insetHairline = Divider(height: 1, indent: 40);

          final isInitialLoading = state.isLoading && account.isEmpty;
          final displayedAccount = isInitialLoading ? _loadingAccount : account;

          return RefreshIndicator(
            color: colorScheme.onSurface,
            onRefresh: () => BlocProvider.of<AccountCubit>(context).load(),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final horizontalPadding = constraints.maxWidth < 360
                    ? AppLayout.pagePadding
                    : AppLayout.pagePaddingWide;
                final detailContent = Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    _PersonalDetailsHeader(account: displayedAccount),
                    const SizedBox(height: AppSpacing.xxl),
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
                                bottom: AppSpacing.lg,
                              ),
                              child: AppErrorBanner(
                                message: state.errorMessage!,
                                onRetry: () =>
                                    BlocProvider.of<AccountCubit>(context)
                                        .load(),
                                onDismiss: () =>
                                    BlocProvider.of<AccountCubit>(context)
                                        .dismissError(),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _ContactDetailRow(
                          icon: AppIcons.account,
                          label: 'Full name',
                          value: displayedAccount.name,
                        ),
                        insetHairline,
                        _ContactDetailRow(
                          icon: AppIcons.phone,
                          label: 'Mobile number',
                          value: displayedAccount.phone,
                          useTabular: true,
                        ),
                        insetHairline,
                        _ContactDetailRow(
                          icon: AppIcons.mail,
                          label: 'Email',
                          value: displayedAccount.email,
                        ),
                      ],
                    ),
                  ],
                );
                return ListView(
                  physics: const AlwaysScrollableScrollPhysics(
                    parent: ClampingScrollPhysics(),
                  ),
                  padding: EdgeInsets.fromLTRB(
                    horizontalPadding,
                    AppSpacing.xl,
                    horizontalPadding,
                    AppSpacing.xxxl,
                  ),
                  children: [
                    if (isInitialLoading)
                      ExcludeSemantics(
                        child: Skeletonizer(
                          key: const ValueKey<String>(
                            'driver-personal-details-loading',
                          ),
                          child: detailContent,
                        ),
                      )
                    else
                      detailContent,
                    const SizedBox(height: AppSpacing.md),
                    Text(
                      'Your personal details are verified with your account and can’t be edited here.',
                      style: context.textStyles.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                  ],
                );
              },
            ),
          );
        },
      ),
    );
  }
}

class const _PersonalDetailsHeader({required this.account})
    extends StatelessWidget {
  final AccountSnapshot account;

  @override
  Widget build(BuildContext context) {
    final textStyles = context.textStyles;

    return Center(
      child: ExcludeSemantics(
        child: DriverAvatar(
          size: 72,
          photoSize: 144,
          child: Container(
            decoration: const BoxDecoration(
              color: AppPalette.amber,
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            padding: const EdgeInsets.all(AppSpacing.md),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                account.initials.isEmpty ? 'D' : account.initials,
                style: textStyles.headlineSmall?.copyWith(
                  color: AppPalette.obsidian,
                  letterSpacing: -0.3,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class const _ContactDetailRow({
  required this.icon,
  required this.label,
  required this.value,
  this.useTabular = false,
}) extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final bool useTabular;

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    final isEmpty = value.trim().isEmpty;
    final baseValueStyle =
        (useTabular ? textStyles.bodyLarge?.tabular : textStyles.bodyLarge)
            ?.copyWith(
              color: isEmpty
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            );

    return Semantics(
      readOnly: true,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.lg),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: ExcludeSemantics(
                child: AppIcon(icon, size: 24, color: colorScheme.onSurface),
              ),
            ),
            const SizedBox(width: AppSpacing.lg),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: textStyles.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(isEmpty ? 'Not provided' : value, style: baseValueStyle),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
