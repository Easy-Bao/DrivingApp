import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_upload_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class const DocumentUploadPage({
  super.key,
  this.pickPhoto,
  this.onBack,
  this.onSignOut,
  this.onContinue,
}) extends StatefulWidget {
  final Future<XFile?> Function()? pickPhoto;
  final VoidCallback? onBack;
  final Future<void> Function()? onSignOut;
  final VoidCallback? onContinue;

  bool get isRequiredStep => onSignOut != null;

  @override
  State<DocumentUploadPage> createState() => _DocumentUploadPageState();
}

class _DocumentUploadPageState extends State<DocumentUploadPage> {
  DriverDocumentType _type = DriverDocumentType.driverLicense;
  Uint8List? _draftBytes;
  String? _draftError;
  bool _isPickingPhoto = false;
  bool _typeChosen = false;

  static const int _maxDocumentBytes = 10 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    unawaited(BlocProvider.of<DocumentUploadCubit>(context).loadSummary());
  }

  void _selectType(DriverDocumentType next) {
    if (next == _type) return;
    setState(() {
      _type = next;
      _typeChosen = true;
      _draftBytes = null;
      _draftError = null;
    });
  }

  void _selectFirstOpenType(DriverDocumentSummary summary) {
    if (_typeChosen || _draftBytes != null) return;
    for (final type in DriverDocumentType.values) {
      if (summary.statusOf(type) == DriverDocumentStatus.approved) continue;
      if (summary.statusOf(type) == DriverDocumentStatus.pending) continue;
      setState(() => _type = type);
      return;
    }
  }

  Future<void> _choosePhoto({ImageSource source = ImageSource.camera}) async {
    if (_isPickingPhoto) return;
    _isPickingPhoto = true;
    File? pickerCopy;
    try {
      final pickPhoto = widget.pickPhoto;
      final usingOverride = source == ImageSource.camera && pickPhoto != null;
      final picked = usingOverride
          ? await pickPhoto()
          : await ImagePicker().pickImage(
              source: source,
              maxWidth: 1800,
              imageQuality: 90,
              preferredCameraDevice: _type == DriverDocumentType.facePhoto
                  ? CameraDevice.front
                  : CameraDevice.rear,
              requestFullMetadata: false,
            );
      if (picked == null) return;
      if (Platform.isAndroid || Platform.isIOS || usingOverride) {
        final file = File(picked.path);
        if (file.isAbsolute) pickerCopy = file;
      }
      if (!mounted) return;
      final bytes = await picked.length() > _maxDocumentBytes
          ? null
          : await picked.readAsBytes();
      if (!mounted) return;
      if (bytes == null || bytes.lengthInBytes > _maxDocumentBytes) {
        setState(() {
          _draftBytes = null;
          _draftError =
              'This photo is larger than 10 MB. Choose a smaller one.';
        });
        return;
      }
      if (_contentType(bytes) == null) {
        setState(() {
          _draftBytes = null;
          _draftError = 'Choose a JPEG or PNG photo.';
        });
        return;
      }
      setState(() {
        _draftBytes = bytes;
        _draftError = null;
      });
      BlocProvider.of<DocumentUploadCubit>(context).reset();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _draftBytes = null;
        _draftError = 'The selected photo could not be loaded. Choose another.';
      });
    } finally {
      try {
        await pickerCopy?.delete();
      } on FileSystemException catch (error) {
        developer.log('Unable to delete the picked photo copy.', error: error);
      }
      _isPickingPhoto = false;
    }
  }

  Future<void> _submit() async {
    final bytes = _draftBytes;
    if (bytes == null) return;
    final contentType = _contentType(bytes);
    if (contentType == null) {
      setState(() => _draftError = 'Choose a JPEG or PNG photo.');
      return;
    }
    await BlocProvider.of<DocumentUploadCubit>(context)
        .submit(type: _type, bytes: bytes, contentType: contentType);
  }

  String? _contentType(Uint8List bytes) {
    if (bytes.length >= 3 &&
        bytes[0] == 0xff &&
        bytes[1] == 0xd8 &&
        bytes[2] == 0xff) {
      return 'image/jpeg';
    }
    if (bytes.length >= 8 &&
        bytes[0] == 0x89 &&
        bytes[1] == 0x50 &&
        bytes[2] == 0x4e &&
        bytes[3] == 0x47 &&
        bytes[4] == 0x0d &&
        bytes[5] == 0x0a &&
        bytes[6] == 0x1a &&
        bytes[7] == 0x0a) {
      return 'image/png';
    }
    return null;
  }

  bool _isSigningOut = false;

  Future<void> _leaveRequiredStep() async {
    final onSignOut = widget.onSignOut;
    if (onSignOut == null || _isSigningOut) return;
    final confirmed = await showAppConfirmDialog(
      context,
      title: 'Sign out?',
      message: 'Sign in again any time to finish verifying your account.',
      confirmLabel: 'Sign out',
      cancelLabel: 'Stay',
      tone: AppConfirmDialogTone.destructive,
      isDestructive: true,
    );
    if (!confirmed || !mounted) return;
    _isSigningOut = true;
    try {
      await onSignOut();
    } catch (_) {
      if (mounted) {
        AppSnackBar.show(
          context,
          'Unable to sign out. Try again.',
          isError: true,
        );
      }
    } finally {
      _isSigningOut = false;
    }
  }

  void _handleBack() {
    if (widget.isRequiredStep) {
      unawaited(_leaveRequiredStep());
      return;
    }
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
      return;
    }
    context.pop();
  }

  void _uploadAnother() {
    final cubit = BlocProvider.of<DocumentUploadCubit>(context);
    setState(() {
      _draftBytes = null;
      _draftError = null;
      _typeChosen = false;
    });
    _selectFirstOpenType(cubit.state.summary);
    cubit.reset();
  }

  Widget _buildCompletionView(
    BuildContext context,
    DriverDocument document,
    DriverDocumentSummary summary,
  ) {
    final colors = context.colorScheme;
    final requiredStep = widget.isRequiredStep;
    final hasMoreToUpload = summary.needsUpload;
    return Center(
      child: SingleChildScrollView(
        physics: const ClampingScrollPhysics(),
        child: AppCompletionView(
          key: const ValueKey('driver-document-upload-complete'),
          title: 'Document submitted',
          message:
              'Your ${document.type.label.toLowerCase()} has been uploaded and is waiting for verification.',
          summary: Container(
            padding: const EdgeInsets.all(AppSpacing.lg),
            decoration: BoxDecoration(
              color: colors.surfaceContainerLowest,
              borderRadius: BorderRadius.circular(AppRadius.lg),
              border: Border.all(color: colors.outlineVariant),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _DocumentSummaryRow(
                  label: 'Document',
                  value: document.type.label,
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
                  child: Divider(
                    height: 1,
                    color: colors.outlineVariant.withValues(alpha: 0.7),
                  ),
                ),
                _DocumentSummaryRow(
                  label: 'Status',
                  value: document.status.label,
                  valueColor: context.semanticColors.info,
                ),
              ],
            ),
          ),
          footnote: 'We will notify you once your document review is complete.',
          primaryActionLabel: requiredStep
              ? (hasMoreToUpload ? 'Next document' : 'Continue')
              : 'Done',
          onPrimaryAction: requiredStep
              ? (hasMoreToUpload ? _uploadAnother : widget.onContinue)
              : _handleBack,
          secondaryActionLabel: requiredStep ? null : 'Upload another',
          onSecondaryAction: requiredStep ? null : _uploadAnother,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<DocumentUploadCubit, DocumentUploadState>(
      listenWhen: (previous, current) =>
          previous.status != current.status ||
          previous.isLoadingSummary != current.isLoadingSummary,
      listener: (context, state) {
        if (!state.isLoadingSummary && state.summaryMessage == null) {
          _selectFirstOpenType(state.summary);
        }
        if (state.status == DocumentUploadStatus.succeeded) {
          unawaited(HapticFeedback.mediumImpact());
          setState(() {
            _draftBytes = null;
            _draftError = null;
          });
        } else if (state.status == DocumentUploadStatus.failed) {
          setState(() => _draftError = state.message);
        }
      },
      child: BlocBuilder<DocumentUploadCubit, DocumentUploadState>(
        buildWhen: (previous, current) =>
            previous.isUploading != current.isUploading,
        builder: (context, state) => PopScope(
          canPop: !state.isUploading && !widget.isRequiredStep,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !state.isUploading && widget.isRequiredStep) {
              _handleBack();
            }
          },
          child: AppSecondaryPage(
            title: widget.isRequiredStep
                ? 'Verify your account'
                : 'Driver Documents',
            onBack: () {
              if (!state.isUploading) _handleBack();
            },
            maxWidth: AppLayout.pageMaxWidth,
            child: _buildBody(context),
          ),
        ),
      ),
    );
  }

  Widget _buildBody(BuildContext context) {
    final colorScheme = context.colorScheme;
    final textStyles = context.textStyles;
    return BlocBuilder<DocumentUploadCubit, DocumentUploadState>(
      builder: (context, state) {
        if (state.status == DocumentUploadStatus.succeeded &&
            state.document != null) {
          return _buildCompletionView(context, state.document!, state.summary);
        }
        final isColdLoading = state.isLoadingSummary && !state.hasLoadedSummary;
        final isInitialLoadError =
            !state.hasLoadedSummary && state.summaryMessage != null;
        final controlsBusy = state.isUploading || isColdLoading;
        final selectedDocument = state.hasLoadedSummary
            ? state.summary.latest[_type]
            : null;
        return LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360
                ? AppLayout.pagePadding
                : AppLayout.pagePaddingWide;
            return RefreshIndicator(
              color: colorScheme.onSurface,
              onRefresh: () =>
                  BlocProvider.of<DocumentUploadCubit>(context).loadSummary(),
              child: SingleChildScrollView(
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
                    Semantics(
                      header: true,
                      child: Text(
                        'Submit a clear photo for review',
                        style: textStyles.titleLarge?.copyWith(
                          fontWeight: FontWeight.w600,
                          letterSpacing: -0.3,
                        ),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xs),
                    Text(
                      state.summary.isComplete ? 'All documents are approved.' : 'Upload your driver license, vehicle papers and a face photo. You can go online once all three are approved.',
                      style: textStyles.bodySmall?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                        height: 1.45,
                      ),
                    ),
                    AnimatedSize(
                      duration: AppMotion.resolveDuration(
                        context,
                        AppMotion.fast,
                      ),
                      curve: AppMotion.easeOut,
                      alignment: Alignment.topCenter,
                      child: state.summaryMessage != null
                          ? Padding(
                              padding: const EdgeInsets.only(
                                top: AppSpacing.md,
                              ),
                              child: AppErrorBanner(
                                message: state.summaryMessage!,
                                onRetry: () => unawaited(
                                  BlocProvider.of<DocumentUploadCubit>(context)
                                      .loadSummary(),
                                ),
                              ),
                            )
                          : const SizedBox.shrink(),
                    ),
                    const SizedBox(height: AppSpacing.lg),
                    if (!isInitialLoadError) ...[
                      ExcludeSemantics(
                        excluding: isColdLoading,
                        child: Skeletonizer(
                          key: const ValueKey<String>(
                            'driver-document-summary-skeleton',
                          ),
                          enabled: isColdLoading,
                          child: DocumentTypeSelector(
                            selected: _type,
                            summary: state.summary,
                            enabled: !controlsBusy,
                            onSelected: _selectType,
                          ),
                        ),
                      ),
                      if (selectedDocument != null &&
                          selectedDocument.status !=
                              DriverDocumentStatus.missing) ...[
                        const SizedBox(height: AppSpacing.md),
                        DocumentStatusNotice(document: selectedDocument),
                      ],
                      const SizedBox(height: AppSpacing.lg),
                      if (widget.isRequiredStep &&
                          state.hasLoadedSummary &&
                          !state.summary.needsUpload) ...[
                        _AllSubmittedNotice(
                          isComplete: state.summary.isComplete,
                          onContinue: widget.onContinue,
                        ),
                        const SizedBox(height: AppSpacing.lg),
                      ],
                      DocumentPhotoPreview(
                        guidance: _type.guidance,
                        bytes: _draftBytes,
                        isUploading: controlsBusy,
                        onChoosePhoto: _choosePhoto,
                      ),
                      if (_draftBytes != null) ...[
                        const SizedBox(height: AppSpacing.xs),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            key: const ValueKey<String>(
                              'driver-document-clear-photo',
                            ),
                            style: AppQuietInteraction.textButtonStyle(
                              colorScheme,
                              foregroundColor: colorScheme.error,
                            ),
                            onPressed: controlsBusy
                                ? null
                                : () => setState(() {
                                    _draftBytes = null;
                                    _draftError = null;
                                  }),
                            child: const Text('Remove photo'),
                          ),
                        ),
                      ],
                      AnimatedSize(
                        duration: AppMotion.resolveDuration(
                          context,
                          AppMotion.fast,
                        ),
                        curve: AppMotion.easeOut,
                        alignment: Alignment.topLeft,
                        child: _draftError != null
                            ? Padding(
                                padding: const EdgeInsets.only(
                                  top: AppSpacing.md,
                                ),
                                child: Semantics(
                                  liveRegion: true,
                                  child: Text(
                                    _draftError!,
                                    key: const ValueKey(
                                      'driver-document-upload-error',
                                    ),
                                    style: textStyles.bodySmall?.copyWith(
                                      color: colorScheme.error,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              )
                            : const SizedBox.shrink(),
                      ),
                      const SizedBox(height: AppSpacing.lg),
                      _buildPhotoSourceActions(
                        context,
                        availableWidth:
                            constraints.maxWidth - (horizontalPadding * 2),
                        isUploading: controlsBusy,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton(
                        key: const ValueKey('driver-document-submit'),
                        onPressed: _draftBytes == null || controlsBusy
                            ? null
                            : _submit,
                        style: AppQuietInteraction.filledButtonStyle(context)
                            .copyWith(
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                        child: state.isUploading
                            ? SizedBox.square(
                                dimension: 20,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: colorScheme.primary,
                                  semanticsLabel: 'Uploading document',
                                ),
                              )
                            : const Text(
                                'Submit document',
                                textAlign: TextAlign.center,
                              ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildPhotoSourceActions(
    BuildContext context, {
    required double availableWidth,
    required bool isUploading,
  }) {
    final buttonStyle = AppQuietInteraction.outlinedButtonStyle(context)
        .copyWith(
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          backgroundColor: const WidgetStatePropertyAll(Colors.transparent),
        );
    final stackButtons =
        availableWidth < 300 || MediaQuery.textScalerOf(context).scale(14) > 18;
    final cameraButton = OutlinedButton.icon(
      key: const ValueKey('driver-document-choose-photo'),
      onPressed: isUploading
          ? null
          : () => _choosePhoto(source: ImageSource.camera),
      style: buttonStyle,
      icon: const AppIcon(AppIcons.camera, size: 16),
      label: Text(
        _draftBytes == null ? 'Camera' : 'Retake',
        textAlign: TextAlign.center,
      ),
    );
    final galleryButton = OutlinedButton.icon(
      key: const ValueKey('driver-document-choose-gallery'),
      onPressed: isUploading
          ? null
          : () => _choosePhoto(source: ImageSource.gallery),
      style: buttonStyle,
      icon: const AppIcon(AppIcons.image, size: 16),
      label: const Text('Gallery', textAlign: TextAlign.center),
    );

    if (_type == DriverDocumentType.facePhoto) return cameraButton;

    if (stackButtons) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          cameraButton,
          const SizedBox(height: AppSpacing.sm),
          galleryButton,
        ],
      );
    }

    return Row(
      children: [
        Expanded(child: cameraButton),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: galleryButton),
      ],
    );
  }
}

class const _AllSubmittedNotice({
  required this.isComplete,
  required this.onContinue,
}) extends StatelessWidget {
  final bool isComplete;
  final VoidCallback? onContinue;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    return Container(
      key: const ValueKey('driver-documents-all-submitted'),
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: colors.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: colors.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            isComplete ? 'All documents approved' : 'All documents submitted',
            style: textStyles.titleSmall?.copyWith(fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            isComplete
                ? 'Your account is verified. Continue to start driving.'
                : 'We are reviewing them. You can go online once they are approved.',
            style: textStyles.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
              height: 1.45,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          FilledButton(
            key: const ValueKey('driver-documents-continue'),
            style: AppQuietInteraction.filledButtonStyle(context),
            onPressed: onContinue,
            child: const Text('Continue'),
          ),
        ],
      ),
    );
  }
}

class const _DocumentSummaryRow({
  required this.label,
  required this.value,
  this.valueColor,
}) extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;

  @override
  Widget build(BuildContext context) {
    final colors = context.colorScheme;
    final textStyles = context.textStyles;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Text(
            label,
            style: textStyles.bodySmall?.copyWith(
              color: colors.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: textStyles.bodyMedium?.copyWith(
              color: valueColor ?? colors.onSurface,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
      ],
    );
  }
}
