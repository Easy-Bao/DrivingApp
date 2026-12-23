import 'dart:async';
import 'dart:developer' as developer;
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/controllers/face_camera.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_checklist.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_photo_frame.dart';
import 'package:driver/src/features/profile/presentation/widgets/document_status_notice.dart';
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
  this.initialType,
}) extends StatefulWidget {
  final Future<XFile?> Function()? pickPhoto;
  final VoidCallback? onBack;
  final Future<void> Function()? onSignOut;
  final VoidCallback? onContinue;
  final DriverDocumentType? initialType;

  bool get isRequiredStep => onSignOut != null;

  @override
  State<DocumentUploadPage> createState() => _DocumentUploadPageState();
}

class _DocumentUploadPageState extends State<DocumentUploadPage> {
  late DriverDocumentType? _openType = widget.initialType;
  Uint8List? _draftBytes;
  String? _draftError;
  bool _isPickingPhoto = false;
  bool _isSigningOut = false;

  static const int _maxDocumentBytes = 10 * 1024 * 1024;

  @override
  void initState() {
    super.initState();
    unawaited(_loadDocuments());
  }

  Future<void> _loadDocuments() async {
    await BlocProvider.of<DocumentUploadCubit>(context).loadSummary();
    if (mounted) _loadSentPhoto();
  }

  void _loadSentPhoto() {
    final cubit = BlocProvider.of<DocumentUploadCubit>(context);
    final document = cubit.state.summary.latest[_openType];
    if (document != null) unawaited(cubit.loadSentPhoto(document));
  }

  void _open(DriverDocumentType type) {
    BlocProvider.of<DocumentUploadCubit>(context).reset();
    setState(() {
      _openType = type;
      _draftBytes = null;
      _draftError = null;
    });
    _loadSentPhoto();
  }

  void _closeDocument() => setState(() {
    _openType = null;
    _draftBytes = null;
    _draftError = null;
  });

  Future<void> _choosePhoto({ImageSource source = ImageSource.camera}) async {
    if (_isPickingPhoto) return;
    _isPickingPhoto = true;
    File? pickerCopy;
    try {
      final pickPhoto = widget.pickPhoto;
      final usingOverride = source == ImageSource.camera && pickPhoto != null;
      final picked = usingOverride
          ? await pickPhoto()
          : _openType == DriverDocumentType.facePhoto
          ? await _takeFacePhoto()
          : await ImagePicker().pickImage(
              source: source,
              maxWidth: 1800,
              imageQuality: 90,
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
        _draftError = _openType == DriverDocumentType.facePhoto
            ? 'The camera could not take your photo. Try again.'
            : 'The selected photo could not be loaded. Choose another.';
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

  Future<XFile?> _takeFacePhoto() async {
    final path = await FaceCamera.takePhoto();
    return path == null ? null : XFile(path);
  }

  Future<void> _submit() async {
    final bytes = _draftBytes;
    final type = _openType;
    if (bytes == null || type == null) return;
    setState(() => _draftError = null);
    final contentType = _contentType(bytes);
    if (contentType == null) {
      setState(() => _draftError = 'Choose a JPEG or PNG photo.');
      return;
    }
    await BlocProvider.of<DocumentUploadCubit>(context)
        .submit(type: type, bytes: bytes, contentType: contentType);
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
    if (_openType != null) {
      _closeDocument();
      return;
    }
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

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<DocumentUploadCubit, DocumentUploadState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, state) {
        if (state.status == DocumentUploadStatus.succeeded) {
          unawaited(HapticFeedback.mediumImpact());
          _closeDocument();
        } else if (state.status == DocumentUploadStatus.failed) {
          setState(() => _draftError = state.message);
        }
      },
      builder: (context, state) {
        final openType = _openType;
        final leavesPage = openType == null && !widget.isRequiredStep;
        return PopScope(
          canPop: !state.isUploading && leavesPage,
          onPopInvokedWithResult: (didPop, _) {
            if (!didPop && !state.isUploading) _handleBack();
          },
          child: AppSecondaryPage(
            title:
                openType?.label ??
                (widget.isRequiredStep
                    ? 'Verify your account'
                    : 'Driver documents'),
            onBack: () {
              if (!state.isUploading) _handleBack();
            },
            child: openType == null
                ? _buildChecklist(context, state)
                : _buildDocument(context, state, openType),
          ),
        );
      },
    );
  }

  Widget _buildChecklist(BuildContext context, DocumentUploadState state) {
    final summary = state.summary;
    final isColdLoading = state.isLoadingSummary && !state.hasLoadedSummary;
    final (title, description) = switch (summary) {
      _ when !state.hasLoadedSummary => _sendHeading,
      DriverDocumentSummary(nextNeeded: null, isComplete: true) => (
        'You’re all set',
        'All your documents are approved.',
      ),
      DriverDocumentSummary(nextNeeded: null) => (
        'We’re checking your documents',
        '${DriverDocument.reviewTime} We’ll notify you when it’s done.',
      ),
      DriverDocumentSummary(verified: true) => (
        'A document needs your attention',
        'Send a new photo to keep your account up to date.',
      ),
      _ => _sendHeading,
    };
    final next = state.hasLoadedSummary ? summary.nextNeeded : null;
    final canContinue =
        widget.isRequiredStep && state.hasLoadedSummary && next == null;
    return RefreshIndicator(
      color: context.colorScheme.onSurface,
      onRefresh: BlocProvider.of<DocumentUploadCubit>(context).loadSummary,
      child: _page([
        if (state.hasLoadedSummary) ...[
          AppStepProgress(
            completed: summary.sentCount,
            total: DriverDocumentType.values.length,
            label:
                '${summary.sentCount} of ${DriverDocumentType.values.length} sent',
          ),
          const SizedBox(height: AppSpacing.xxl),
        ],
        Semantics(
          header: true,
          child: Text(title, style: context.textStyles.headlineSmall),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(description, style: _mutedStyle),
        const SizedBox(height: AppSpacing.xxl),
        if (state.summaryMessage case final message?) ...[
          AppErrorBanner(
            message: message,
            onRetry: () => unawaited(
              BlocProvider.of<DocumentUploadCubit>(context).loadSummary(),
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
        ],
        if (state.hasLoadedSummary || state.summaryMessage == null) ...[
          ExcludeSemantics(
            excluding: isColdLoading,
            child: Skeletonizer(
              key: const ValueKey<String>('driver-document-summary-skeleton'),
              enabled: isColdLoading,
              child: DocumentChecklist(
                summary: summary,
                onOpen: isColdLoading ? null : _open,
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            'Passengers you drive can see your face photo. Only our review team can see the rest.',
            style: context.textStyles.bodySmall?.copyWith(
              color: context.colorScheme.onSurfaceVariant,
            ),
          ),
        ],
        if (next != null) ...[
          const SizedBox(height: AppSpacing.xxl),
          FilledButton(
            key: const ValueKey('driver-documents-next'),
            onPressed: () => _open(next),
            child: Text(
              'Add ${next.label.toLowerCase()}',
              textAlign: TextAlign.center,
            ),
          ),
        ] else if (canContinue) ...[
          const SizedBox(height: AppSpacing.xxl),
          FilledButton(
            key: const ValueKey('driver-documents-continue'),
            onPressed: widget.onContinue,
            child: const Text('Continue'),
          ),
        ],
      ]),
    );
  }

  static const (String, String) _sendHeading = (
    'Send your documents',
    'You can go online once all of them are approved.',
  );

  Widget _buildDocument(
    BuildContext context,
    DocumentUploadState state,
    DriverDocumentType type,
  ) {
    final document = state.summary.latest[type];
    final hasDraft = _draftBytes != null;
    final canSend = state.summary.canSend(type);
    final isUploading = state.isUploading;
    final takePhoto = isUploading ? null : () => unawaited(_choosePhoto());
    return _page([
      if (document != null && !hasDraft) ...[
        DocumentStatusNotice(document: document, isLocked: !canSend),
        const SizedBox(height: AppSpacing.lg),
      ],
      if (document != null && !hasDraft)
        SentDocumentFrame(
          document: document,
          bytes: state.sentPhotos[document.id],
          isUnavailable: state.unavailablePhotoId == document.id,
          onRetry: _loadSentPhoto,
        )
      else
        DocumentPhotoFrame(
          type: type,
          bytes: _draftBytes,
          onTakePhoto: takePhoto,
        ),
      if (_draftError case final error?) ...[
        const SizedBox(height: AppSpacing.md),
        AppErrorBanner(
          key: const ValueKey('driver-document-upload-error'),
          message: error,
        ),
      ],
      if (canSend) ...[
        const SizedBox(height: AppSpacing.xl),
        Text(
          hasDraft ? 'Check before you send' : 'For a photo we can approve',
          style: context.textStyles.titleSmall,
        ),
        for (final tip in type.photoTips) ...[
          const SizedBox(height: AppSpacing.sm),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(child: Text('•', style: _mutedStyle)),
              const SizedBox(width: AppSpacing.sm),
              Expanded(child: Text(tip, style: _mutedStyle)),
            ],
          ),
        ],
        const SizedBox(height: AppSpacing.xxl),
        if (hasDraft) ...[
          FilledButton(
            key: const ValueKey('driver-document-submit'),
            onPressed: isUploading ? null : () => unawaited(_submit()),
            child: isUploading
                ? SizedBox.square(
                    dimension: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: context.colorScheme.onSurfaceVariant,
                      semanticsLabel: 'Sending photo',
                    ),
                  )
                : const Text('Send photo'),
          ),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            key: const ValueKey('driver-document-choose-photo'),
            onPressed: takePhoto,
            child: const Text('Take again'),
          ),
        ] else if (state.summary.needsPhoto(type))
          FilledButton(
            key: const ValueKey('driver-document-choose-photo'),
            onPressed: takePhoto,
            child: const Text('Take photo'),
          )
        else
          OutlinedButton(
            key: const ValueKey('driver-document-choose-photo'),
            onPressed: takePhoto,
            child: const Text('Take a new photo'),
          ),
        if (type != DriverDocumentType.facePhoto) ...[
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            key: const ValueKey('driver-document-choose-gallery'),
            onPressed: isUploading
                ? null
                : () => unawaited(_choosePhoto(source: ImageSource.gallery)),
            child: const Text('Choose from gallery'),
          ),
        ],
      ],
    ]);
  }

  TextStyle? get _mutedStyle => context.textStyles.bodyMedium?.copyWith(
    color: context.colorScheme.onSurfaceVariant,
    height: 1.45,
  );

  Widget _page(List<Widget> children) => SingleChildScrollView(
    key: ValueKey<DriverDocumentType?>(_openType),
    physics: const AlwaysScrollableScrollPhysics(
      parent: ClampingScrollPhysics(),
    ),
    padding: const EdgeInsets.fromLTRB(
      AppLayout.pagePaddingWide,
      AppSpacing.lg,
      AppLayout.pagePaddingWide,
      AppSpacing.xxxl,
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: children,
    ),
  );
}
