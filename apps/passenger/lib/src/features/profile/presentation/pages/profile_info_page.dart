import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:core_domain/core_domain.dart';
import 'package:design_system/design_system.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:passenger/src/features/auth/auth_routes.dart';
import 'package:passenger/src/features/auth/presentation/bloc/session/session_bloc.dart';
import 'package:passenger/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:passenger/src/features/profile/presentation/bloc/profile_cubit.dart';
import 'package:passenger/src/features/profile/presentation/profile_display.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_avatar.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_info_sections.dart';
import 'package:passenger/src/features/profile/presentation/widgets/profile_photo_viewer.dart';
import 'package:skeletonizer/skeletonizer.dart';

class ProfileInfoPage extends StatefulWidget {
  const ProfileInfoPage({super.key, this.pickPhoto});

  final Future<XFile?> Function(ImageSource source)? pickPhoto;

  @override
  State<ProfileInfoPage> createState() => _ProfileInfoPageState();
}

class _ProfileInfoPageState extends State<ProfileInfoPage> {
  static const _genderOptions = <String>[
    'Female',
    'Male',
    'Non-binary',
    'Prefer not to say',
  ];

  final _nameController = TextEditingController();
  final _loadingNameController = TextEditingController(text: 'Passenger Name');
  final _avatarKey = GlobalKey();

  String _gender = 'Prefer not to say';
  String _avatarPath = '';
  AvatarImage? _avatar;
  String _savedAddress = '';
  String _phone = '';
  String _email = '';

  String _initialName = '';
  String _initialGender = 'Prefer not to say';
  String _initialAvatarPath = '';
  String _displayedName = '';

  bool _isApplyingProfile = false;
  bool _isDirty = false;
  bool _isSaving = false;
  bool _isPickingPhoto = false;
  bool _isViewingPhoto = false;
  String? _nameError;

  @override
  void initState() {
    super.initState();
    _applyProfile(BlocProvider.of<ProfileCubit>(context).state);
    _nameController.addListener(_onNameChanged);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _loadingNameController.dispose();
    super.dispose();
  }

  void _applyProfile(ProfileState profile) {
    _isApplyingProfile = true;
    final email = profile.email.trim();
    final session = BlocProvider.of<SessionBloc>(context).state;
    final name = resolveProfileName(
      name: profile.name,
      email: email,
      sessionName: session is AuthenticatedSession ? session.passengerName : '',
    );

    _nameController.text = name;
    _phone = formatProfilePhone(profile.phone);
    _email = email;
    _gender = _normalizeGender(profile.gender);
    _avatarPath = profile.avatarPath;
    _avatar = profile.avatar;
    _savedAddress = profile.address;
    _initialName = name;
    _initialGender = _gender;
    _initialAvatarPath = _avatarPath;
    _displayedName = name;
    _nameError = null;
    _isDirty = false;
    _isApplyingProfile = false;
  }

  void _onNameChanged() {
    if (_isApplyingProfile || !mounted) return;
    final trimmed = _nameController.text.trim();
    final dirty = _draftHasChanges;
    final clearError = _nameError != null && trimmed.isNotEmpty;
    if (_isDirty == dirty && !clearError && _displayedName == trimmed) return;
    setState(() {
      _displayedName = trimmed;
      _isDirty = dirty;
      if (clearError) {
        _nameError = null;
      }
    });
  }

  bool get _draftHasChanges =>
      _nameController.text.trim() != _initialName ||
      _gender != _initialGender ||
      _avatarPath != _initialAvatarPath;

  void _discardChanges() {
    if (!_isDirty || _isSaving) return;
    setState(() {
      _isApplyingProfile = true;
      _nameController.text = _initialName;
      _gender = _initialGender;
      _avatarPath = _initialAvatarPath;
      _displayedName = _initialName;
      _nameError = null;
      _isDirty = false;
      _isApplyingProfile = false;
    });
  }

  Future<void> _saveProfile() async {
    if (!_isDirty || _isSaving) return;
    _nameError = null;

    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _nameError = 'Enter your name.');
      return;
    }

    setState(() => _isSaving = true);
    final didUpdate = await BlocProvider.of<ProfileCubit>(context)
        .updateProfile(
          name: name,
          address: _savedAddress,
          gender: _gender,
          avatarPath: _avatarPath,
        );
    if (!mounted) return;

    setState(() => _isSaving = false);
    if (!didUpdate) {
      final state = BlocProvider.of<ProfileCubit>(context).state;
      AppSnackBar.show(
        context,
        state.saveErrorMessage ?? 'Unable to update your profile. Try again.',
        isError: true,
      );
      return;
    }

    _applyProfile(BlocProvider.of<ProfileCubit>(context).state);
    setState(() {});
    AppSnackBar.show(context, 'Profile updated.');
  }

  bool get _hasProfilePhoto => _avatarPath.trim().isNotEmpty || _avatar != null;

  Rect? _resolveAvatarRect() {
    final renderObject = _avatarKey.currentContext?.findRenderObject();
    if (renderObject is! RenderBox || !renderObject.hasSize) return null;
    final topLeft = renderObject.localToGlobal(Offset.zero);
    return topLeft & renderObject.size;
  }

  Future<void> _openPhotoActions() async {
    if (_isPickingPhoto || _isSaving || _isViewingPhoto) return;
    _isPickingPhoto = true;
    try {
      final action = await _choosePhotoAction();
      if (!mounted || action == null) return;
      if (action == _ProfilePhotoAction.view) {
        _isPickingPhoto = false;
        setState(() => _isViewingPhoto = true);
        try {
          await showProfilePhotoViewer(
            context,
            imagePath: _avatarPath,
            image: _avatar,
            resolveSourceRect: _resolveAvatarRect,
            previewCacheWidth: ProfileAvatar.cacheWidthFor(
              context,
              ProfileInfoHero.avatarSize,
            ),
          );
        } finally {
          if (mounted) {
            setState(() => _isViewingPhoto = false);
          }
        }
        return;
      }
      final source = action == _ProfilePhotoAction.camera
          ? ImageSource.camera
          : ImageSource.gallery;
      final pickPhoto = widget.pickPhoto;
      final picked = pickPhoto != null
          ? await pickPhoto(source)
          : await ImagePicker().pickImage(
              source: source,
              maxWidth: 900,
              imageQuality: 86,
            );
      if (!mounted || picked == null) return;
      try {
        int? fileSize;
        if (!kIsWeb && picked.path.isNotEmpty) {
          final file = File(picked.path);
          if (await file.exists()) {
            fileSize = await file.length();
          }
        }
        if (fileSize == null && (kIsWeb || picked.path.isEmpty)) {
          fileSize = await picked.length();
        }
        if (fileSize != null && fileSize > ProfileRepository.maxAvatarBytes) {
          if (!mounted) return;
          AppSnackBar.show(
            context,
            'Choose a photo up to 2 MB.',
            isError: true,
          );
          return;
        }
      } catch (_) {}
      if (!mounted) return;
      setState(() {
        _avatarPath = picked.path;
        _isDirty = _draftHasChanges;
      });
    } on PlatformException catch (error) {
      if (!mounted) return;
      final denied = error.code.contains('access_denied');
      AppSnackBar.show(
        context,
        denied
            ? 'Allow camera and photo access in Settings to add a photo.'
            : 'Unable to choose a photo. Try again.',
        isError: true,
      );
    } catch (error, stackTrace) {
      developer.log(
        'Unable to choose passenger profile photo.',
        error: error,
        stackTrace: stackTrace,
      );
      if (!mounted) return;
      AppSnackBar.show(
        context,
        'Unable to choose a photo. Try again.',
        isError: true,
      );
    } finally {
      _isPickingPhoto = false;
    }
  }

  Future<_ProfilePhotoAction?> _choosePhotoAction() =>
      showModalBottomSheet<_ProfilePhotoAction>(
        context: context,
        useRootNavigator: true,
        useSafeArea: true,
        showDragHandle: false,
        backgroundColor: Colors.transparent,
        elevation: 0,
        sheetAnimationStyle: AnimationStyle(
          duration: AppMotion.resolveDuration(context, AppMotion.sheet),
          reverseDuration: AppMotion.resolveDuration(
            context,
            AppMotion.routeReverse,
          ),
          curve: AppMotion.drawer,
          reverseCurve: AppMotion.drawerReverse,
        ),
        builder: (sheetContext) {
          final colorScheme = sheetContext.colorScheme;
          return AppBottomSheetContainer(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.sm,
              AppSpacing.md,
              AppSpacing.sm,
              AppSpacing.md,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (_hasProfilePhoto)
                  ListTile(
                    key: const ValueKey<String>('passenger-photo-view'),
                    leading: ExcludeSemantics(
                      child: AppIcon(
                        AppIcons.eye,
                        size: 20,
                        color: colorScheme.onSurface,
                      ),
                    ),
                    title: const Text('View profile picture'),
                    onTap: () =>
                        Navigator.of(sheetContext)
                            .pop(_ProfilePhotoAction.view),
                  ),
                ListTile(
                  key: const ValueKey<String>('passenger-photo-take'),
                  leading: ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.camera,
                      size: 20,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  title: const Text('Take photo'),
                  onTap: () =>
                      Navigator.of(sheetContext)
                          .pop(_ProfilePhotoAction.camera),
                ),
                ListTile(
                  key: const ValueKey<String>('passenger-photo-library'),
                  leading: ExcludeSemantics(
                    child: AppIcon(
                      AppIcons.image,
                      size: 20,
                      color: colorScheme.onSurface,
                    ),
                  ),
                  title: const Text('Choose from library'),
                  onTap: () =>
                      Navigator.of(sheetContext)
                          .pop(_ProfilePhotoAction.gallery),
                ),
              ],
            ),
          );
        },
      );

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;

    return BlocListener<SessionBloc, SessionState>(
      listenWhen: (_, current) =>
          current is GuestSession || current is SessionFailure,
      listener: _handleSessionState,
      child: BlocListener<ProfileCubit, ProfileState>(
        listenWhen: (previous, current) =>
            previous.name != current.name ||
            previous.phone != current.phone ||
            previous.email != current.email ||
            previous.address != current.address ||
            previous.gender != current.gender ||
            previous.avatarPath != current.avatarPath ||
            previous.avatarUrl != current.avatarUrl ||
            previous.avatar != current.avatar,
        listener: (_, state) {
          if (!_isDirty && !_isSaving) {
            _applyProfile(state);
            if (mounted) setState(() {});
          }
        },
        child: PopScope(
          canPop: !_isDirty || _isSaving,
          onPopInvokedWithResult: (didPop, _) {
            if (didPop) return;
            unawaited(_handleUnsavedBackNavigation());
          },
          child: Scaffold(
            backgroundColor: context.canvasColor,
            appBar: AppBar(
              backgroundColor: context.canvasColor,
              scrolledUnderElevation: 0,
              leading: IconButton(
                onPressed: () => Navigator.of(context).maybePop(),
                tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                style: AppQuietInteraction.iconButtonStyle(colorScheme),
                icon: AppIcon(
                  AppIcons.arrowLeft,
                  color: colorScheme.onSurface,
                  size: 20,
                ),
              ),
              title: Text(
                'Personal details',
                style: context.textStyles.titleMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.2,
                  color: colorScheme.onSurface,
                ),
              ),
              centerTitle: true,
              bottom: PreferredSize(
                preferredSize: const Size.fromHeight(1),
                child: Divider(
                  height: 1,
                  thickness: 1,
                  color: colorScheme.outlineVariant.withValues(alpha: 0.7),
                ),
              ),
            ),
            bottomNavigationBar: _isDirty
                ? ProfileInfoSaveBar(
                    isSaving: _isSaving,
                    onDiscard: _discardChanges,
                    onSave: () => unawaited(_saveProfile()),
                  )
                : null,
            body: SafeArea(
              top: false,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final horizontalPadding = constraints.maxWidth < 360
                      ? AppLayout.pagePadding
                      : AppLayout.pagePaddingWide;
                  return SingleChildScrollView(
                    key: const ValueKey<String>(
                      'passenger-profile-info-scroll',
                    ),
                    physics: const ClampingScrollPhysics(),
                    padding: EdgeInsets.fromLTRB(
                      horizontalPadding,
                      AppSpacing.xxl,
                      horizontalPadding,
                      AppSpacing.xxxl,
                    ),
                    child: Center(
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 560),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            BlocBuilder<ProfileCubit, ProfileState>(
                              buildWhen: (previous, current) =>
                                  previous.isInitialLoading !=
                                      current.isInitialLoading ||
                                  previous.errorMessage != current.errorMessage,
                              builder: (context, profileState) => Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  if (!_isSaving && !_isDirty)
                                    if (profileState.errorMessage
                                        case final errorMessage?) ...[
                                      AppErrorBanner(
                                        message: errorMessage,
                                        onRetry: () => unawaited(
                                          BlocProvider.of<ProfileCubit>(context)
                                              .loadProfile(),
                                        ),
                                      ),
                                      const SizedBox(height: AppSpacing.lg),
                                    ],
                                ],
                              ),
                            ),
                            BlocBuilder<ProfileCubit, ProfileState>(
                              buildWhen: (previous, current) =>
                                  previous.isInitialLoading !=
                                  current.isInitialLoading,
                              builder: (context, profileState) =>
                                  profileState.isInitialLoading
                                  ? ExcludeSemantics(
                                      child: Skeletonizer(
                                        key: const ValueKey<String>(
                                          'passenger-profile-info-loading',
                                        ),
                                        child: _profileSections(
                                          context,
                                          loading: true,
                                        ),
                                      ),
                                    )
                                  : _profileSections(context, loading: false),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _profileSections(BuildContext context, {required bool loading}) {
    final colorScheme = context.colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ProfileInfoHero(
          avatarKey: loading ? null : _avatarKey,
          hidePhoto: _isViewingPhoto,
          initials: profileInitials(
            loading ? _loadingNameController.text : _displayedName,
          ),
          avatarPath: loading ? '' : _avatarPath,
          avatar: loading ? null : _avatar,
          onPickPhoto: loading ? () {} : () => unawaited(_openPhotoActions()),
        ),
        const SizedBox(height: AppSpacing.xxxl),
        const ProfileInfoSectionHeader(title: 'Profile'),
        const SizedBox(height: AppSpacing.sm),
        ProfileInfoEditableCard(
          nameController: loading ? _loadingNameController : _nameController,
          nameError: loading ? null : _nameError,
          gender: _gender,
          genderOptions: _genderOptions,
          onGenderChanged: (gender) {
            setState(() {
              _gender = gender;
              _isDirty = _draftHasChanges;
            });
          },
        ),
        const SizedBox(height: AppSpacing.xxl),
        const ProfileInfoSectionHeader(title: 'Contact'),
        const SizedBox(height: AppSpacing.sm),
        ProfileInfoContactCard(
          phone: loading ? '09170000000' : _phone,
          email: loading ? 'passenger@example.com' : _email,
        ),
        const SizedBox(height: AppSpacing.sm),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs),
          child: Text(
            'Your mobile number and email are linked to '
            "your sign-in and can't be changed here.",
            style: context.textStyles.bodySmall?.copyWith(
              color: colorScheme.onSurfaceVariant,
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }

  Future<void> _handleUnsavedBackNavigation() async {
    final discard = await showAppConfirmDialog(
      context,
      title: 'Discard unsaved changes?',
      message: 'Your profile edits have not been saved yet.',
      confirmLabel: 'Discard changes',
      cancelLabel: 'Keep editing',
      confirmButtonKey: const ValueKey<String>(
        'passenger-profile-discard-confirm',
      ),
      tone: AppConfirmDialogTone.warning,
      isDestructive: true,
    );
    if (discard && mounted && context.mounted) {
      setState(() => _isDirty = false);
      Navigator.of(context).pop();
    }
  }

  void _handleSessionState(BuildContext context, SessionState state) {
    switch (state) {
      case GuestSession() || SessionFailure():
        const SignInRoute().go(context);
      case SessionLoading() || AuthenticatedSession():
        break;
    }
  }

  String _normalizeGender(String gender) {
    final normalized = gender.trim();
    return _genderOptions.contains(normalized)
        ? normalized
        : 'Prefer not to say';
  }
}

enum _ProfilePhotoAction { view, camera, gallery }
