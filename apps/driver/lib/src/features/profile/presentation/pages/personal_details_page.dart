import 'dart:async';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_cubit.dart';
import 'package:driver/src/features/profile/presentation/bloc/account/account_state.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/driver_photo_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/account_detail_row.dart';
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
                        AccountDetailRow(
                          icon: AppIcons.account,
                          label: 'Full name',
                          value: displayedAccount.name,
                        ),
                        insetHairline,
                        AccountDetailRow(
                          icon: AppIcons.phone,
                          label: 'Mobile number',
                          value: displayedAccount.phone,
                          useTabular: true,
                        ),
                        insetHairline,
                        AccountDetailRow(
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
    extends StatefulWidget {
  final AccountSnapshot account;

  @override
  State<_PersonalDetailsHeader> createState() => _PersonalDetailsHeaderState();
}

class _PersonalDetailsHeaderState extends State<_PersonalDetailsHeader> {
  static const double _photoSize = 144;

  final _avatarKey = GlobalKey();
  bool _isViewingPhoto = false;

  Rect? _avatarRect() {
    final box = _avatarKey.currentContext?.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return null;
    return box.localToGlobal(Offset.zero) & box.size;
  }

  Future<void> _viewPhoto(Uint8List photo) async {
    if (_isViewingPhoto) return;
    setState(() => _isViewingPhoto = true);
    await showProfilePhotoViewer(
      context,
      imagePath: '',
      bytes: photo,
      alignment: DriverAvatar.photoAlignment,
      resolveSourceRect: _avatarRect,
      previewCacheWidth: DriverAvatar.cacheWidthFor(context, _photoSize),
    );
    if (mounted) setState(() => _isViewingPhoto = false);
  }

  @override
  Widget build(BuildContext context) {
    final photo = context.watch<DriverPhotoCubit?>()?.state;
    final initials = widget.account.initials;
    final avatar = Visibility(
      visible: !_isViewingPhoto,
      maintainSize: true,
      maintainAnimation: true,
      maintainState: true,
      child: DriverAvatar(
        key: _avatarKey,
        size: 72,
        photoSize: _photoSize,
        child: Container(
          decoration: BoxDecoration(
            color: context.colorScheme.primary,
            shape: BoxShape.circle,
          ),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(AppSpacing.md),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              initials.isEmpty ? 'D' : initials,
              style: context.textStyles.headlineSmall?.copyWith(
                color: context.colorScheme.onPrimary,
                letterSpacing: -0.3,
              ),
            ),
          ),
        ),
      ),
    );
    if (photo == null) return Center(child: ExcludeSemantics(child: avatar));
    void viewPhoto() => unawaited(_viewPhoto(photo));
    return Center(
      child: Semantics(
        button: true,
        label: 'View profile photo',
        onTap: viewPhoto,
        excludeSemantics: true,
        child: AppPressable(
          child: InkWell(
            key: const ValueKey<String>('driver-view-photo'),
            onTap: viewPhoto,
            customBorder: const CircleBorder(),
            enableFeedback: false,
            splashFactory: NoSplash.splashFactory,
            highlightColor: Colors.transparent,
            hoverColor: Colors.transparent,
            overlayColor: AppQuietInteraction.focusOverlay(
              context.colorScheme.primary,
            ),
            child: avatar,
          ),
        ),
      ),
    );
  }
}
