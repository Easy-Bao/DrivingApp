import 'dart:async';
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_upload_widgets.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router_modular/go_router_modular.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

class const DocumentUploadPage({super.key, this.pickPhoto, this.onBack})
    extends StatefulWidget {
  final Future<XFile?> Function()? pickPhoto;
  final VoidCallback? onBack;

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
              maxWidth: source == ImageSource.camera ? 1800 : null,
              imageQuality: source == ImageSource.camera ? 90 : null,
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
      } on FileSystemException {}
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

  void _handleBack() {
    final onBack = widget.onBack;
    if (onBack != null) {
      onBack();
      return;
    }
    context.pop();
  }

  void _uploadAnother() {
    setState(() {
      _draftBytes = null;
      _draftError = null;
    });
    BlocProvider.of<DocumentUploadCubit>(context).reset();
  }

  Widget _buildCompletionView(BuildContext context, DriverDocument document) {
    final colors = context.colorScheme;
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
          primaryActionLabel: 'Done',
          onPrimaryAction: _handleBack,
          secondaryActionLabel: 'Upload another',
          onSecondaryAction: _uploadAnother,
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
          canPop: !state.isUploading,
          child: AppSecondaryPage(
            title: 'Driver Documents',
            onBack: () {
              if (!state.isUploading) _handleBack();
            },
            maxWidth: 560,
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
          return _buildCompletionView(context, state.document!);
        }
        return LayoutBuilder(
          builder: (context, constraints) {
            final horizontalPadding = constraints.maxWidth < 360
                ? AppLayout.pagePadding
                : AppLayout.pagePaddingWide;
            return SingleChildScrollView(
              physics: const ClampingScrollPhysics(),
              padding: EdgeInsets.fromLTRB(
                horizontalPadding,
                AppSpacing.sm,
                horizontalPadding,
                AppSpacing.xxxl,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Submit a clear photo for review',
                    style: textStyles.titleLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xs),
                  Text(
                    state.summary.isComplete ? 'All documents are approved.' : 'You can go online once all four documents are approved.',
                    style: textStyles.bodySmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                      height: 1.45,
                    ),
                  ),
                  if (state.summaryMessage case final summaryMessage?) ...[
                    const SizedBox(height: AppSpacing.md),
                    AppErrorBanner(
                      message: summaryMessage,
                      onRetry: () => unawaited(
                        BlocProvider.of<DocumentUploadCubit>(context)
                            .loadSummary(),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  DocumentTypeSelector(
                    selected: _type,
                    summary: state.summary,
                    enabled: !state.isUploading,
                    onSelected: _selectType,
                  ),
                  const SizedBox(height: AppSpacing.lg),
                  DocumentPhotoPreview(
                    bytes: _draftBytes,
                    isUploading: state.isUploading,
                    onChoosePhoto: _choosePhoto,
                  ),
                  if (_draftError case final draftError?) ...[
                    const SizedBox(height: AppSpacing.md),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        draftError,
                        key: const ValueKey('driver-document-upload-error'),
                        style: textStyles.bodySmall?.copyWith(
                          color: colorScheme.error,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: AppSpacing.lg),
                  OutlinedButton(
                    key: const ValueKey('driver-document-choose-photo'),
                    onPressed: state.isUploading
                        ? null
                        : () => _choosePhoto(source: ImageSource.camera),
                    style:
                        OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSize.controlHeight,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          foregroundColor: colorScheme.onSurface,
                          backgroundColor: Colors.transparent,
                          side: BorderSide(color: colorScheme.outlineVariant),
                          enableFeedback: false,
                          splashFactory: NoSplash.splashFactory,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ).copyWith(
                          overlayColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.focused)) {
                              return colorScheme.primary.withValues(
                                alpha: 0.12,
                              );
                            }
                            return Colors.transparent;
                          }),
                        ),
                    child: Text(
                      _draftBytes == null ? 'Take a photo' : 'Retake photo',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm),
                  OutlinedButton(
                    key: const ValueKey('driver-document-choose-gallery'),
                    onPressed: state.isUploading
                        ? null
                        : () => _choosePhoto(source: ImageSource.gallery),
                    style:
                        OutlinedButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSize.controlHeight,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          foregroundColor: colorScheme.onSurface,
                          backgroundColor: Colors.transparent,
                          side: BorderSide(color: colorScheme.outlineVariant),
                          enableFeedback: false,
                          splashFactory: NoSplash.splashFactory,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ).copyWith(
                          overlayColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.focused)) {
                              return colorScheme.primary.withValues(
                                alpha: 0.12,
                              );
                            }
                            return Colors.transparent;
                          }),
                        ),
                    child: const Text(
                      'Choose from gallery',
                      textAlign: TextAlign.center,
                    ),
                  ),
                  const SizedBox(height: AppSpacing.sm + 2),
                  FilledButton(
                    key: const ValueKey('driver-document-submit'),
                    onPressed: _draftBytes == null || state.isUploading
                        ? null
                        : _submit,
                    style:
                        FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(
                            AppSize.controlHeight,
                          ),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.lg,
                            vertical: AppSpacing.sm,
                          ),
                          backgroundColor: colorScheme.primary,
                          foregroundColor: colorScheme.onPrimary,
                          elevation: 0,
                          enableFeedback: false,
                          splashFactory: NoSplash.splashFactory,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(AppRadius.lg),
                          ),
                        ).copyWith(
                          overlayColor: WidgetStateProperty.resolveWith((
                            states,
                          ) {
                            if (states.contains(WidgetState.focused)) {
                              return colorScheme.onPrimary.withValues(
                                alpha: 0.16,
                              );
                            }
                            return Colors.transparent;
                          }),
                        ),
                    child: state.isUploading
                        ? SizedBox.square(
                            dimension: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: colorScheme.onPrimary,
                            ),
                          )
                        : const Text(
                            'Submit document',
                            textAlign: TextAlign.center,
                          ),
                  ),
                ],
              ),
            );
          },
        );
      },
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
        Flexible(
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
