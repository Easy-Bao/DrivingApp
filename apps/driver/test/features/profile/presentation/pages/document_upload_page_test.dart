import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/pages/document_upload_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:skeletonizer/skeletonizer.dart';

class _FakeDocumentRepository implements DocumentRepository {
  _FakeDocumentRepository({
    this.documents = const <DriverDocument>[],
    this.summaryCompleter,
  });

  final List<DriverDocument> documents;
  final Completer<Result<DriverDocumentSummary, Failure>>? summaryCompleter;
  int uploadCount = 0;

  @override
  Future<Result<DriverDocumentSummary, Failure>> fetchSummary() async =>
      summaryCompleter?.future ??
      Ok(DriverDocumentSummary.fromDocuments(documents));

  @override
  Future<Result<DriverDocument, Failure>> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) async {
    uploadCount++;
    return Ok(
      DriverDocument(
        id: 1,
        type: type,
        status: DriverDocumentStatus.pending,
        contentType: contentType,
      ),
    );
  }
}

final Uint8List _pngBytes = Uint8List.fromList(<int>[
  0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a, //
]);

class _CountingXFile extends XFile {
  _CountingXFile(super.bytes)
    : super.fromData(name: 'license.png', mimeType: 'image/png');

  int readCount = 0;

  @override
  Future<Uint8List> readAsBytes() {
    readCount++;
    return super.readAsBytes();
  }
}

void main() {
  testWidgets('deletes the picker copy before the document is uploaded', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync();
    addTearDown(() => directory.deleteSync(recursive: true));
    final photo = File('${directory.path}/license.png')
      ..writeAsBytesSync(_pngBytes);
    final cubit = DocumentUploadCubit(_FakeDocumentRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(pickPhoto: () async => XFile(photo.path)),
        ),
      ),
    );
    final choosePhoto = find.byKey(
      const ValueKey('driver-document-choose-photo'),
    );
    await tester.ensureVisible(choosePhoto);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(choosePhoto);
      for (var attempt = 0; attempt < 20 && photo.existsSync(); attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();

    expect(photo.existsSync(), isFalse);
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsOneWidget,
    );
  });

  testWidgets('previews a captured photo before upload', (tester) async {
    final repository = _FakeDocumentRepository();
    final cubit = DocumentUploadCubit(repository);
    addTearDown(cubit.close);
    final photo = _CountingXFile(_pngBytes);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(pickPhoto: () async => photo),
        ),
      ),
    );

    await _tapChoosePhoto(tester);
    await tester.pumpAndSettle();
    expect(photo.readCount, 1);
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsOneWidget,
    );
    expect(repository.uploadCount, 0);

    await tester.pump();
    expect(photo.readCount, 1);
    final submitButton = find.byKey(const ValueKey('driver-document-submit'));
    await tester.ensureVisible(submitButton);
    await tester.pumpAndSettle();
    await tester.tap(submitButton);
    await tester.pumpAndSettle();
    expect(repository.uploadCount, 1);
    expect(photo.readCount, 1);
    expect(
      find.byKey(const ValueKey('driver-document-upload-complete')),
      findsOneWidget,
    );
    expect(find.text('Document submitted'), findsOneWidget);
    expect(find.text('Driver license'), findsOneWidget);
    expect(find.text('Pending review'), findsOneWidget);

    await tester.tap(find.text('Upload another'));
    await tester.pumpAndSettle();
    expect(find.text('Submit a clear photo for review'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('driver-document-submit')),
      findsOneWidget,
    );
  });

  testWidgets('switches document type cleanly and disables platform splashes', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(320, 640));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final repository = _FakeDocumentRepository();
    final cubit = DocumentUploadCubit(repository);
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: const TextScaler.linear(2)),
          child: child!,
        ),
        home: BlocProvider.value(
          value: cubit,
          child: const DocumentUploadPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    final registrationOption = find.byKey(
      const ValueKey<String>('driver-document-type-registration'),
    );
    await tester.ensureVisible(registrationOption);
    await tester.pumpAndSettle();
    await tester.tap(registrationOption);
    await tester.pumpAndSettle();

    final chooseFinder = find.byKey(
      const ValueKey('driver-document-choose-photo'),
    );
    await tester.ensureVisible(chooseFinder);
    final chooseButton = tester.widget<OutlinedButton>(chooseFinder);
    expect(chooseButton.style?.enableFeedback, isFalse);
    expect(chooseButton.style?.splashFactory, NoSplash.splashFactory);

    final submitFinder = find.byKey(const ValueKey('driver-document-submit'));
    await tester.ensureVisible(submitFinder);
    final submitButton = tester.widget<FilledButton>(submitFinder);
    expect(submitButton.style?.enableFeedback, isFalse);
    expect(submitButton.style?.splashFactory, NoSplash.splashFactory);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows each required document status and clears the photo on '
      'type switch', (tester) async {
    final repository = _FakeDocumentRepository(
      documents: const <DriverDocument>[
        DriverDocument(
          id: 2,
          type: DriverDocumentType.driverLicense,
          status: DriverDocumentStatus.approved,
          contentType: 'image/png',
        ),
        DriverDocument(
          id: 1,
          type: DriverDocumentType.driverLicense,
          status: DriverDocumentStatus.rejected,
          contentType: 'image/png',
        ),
        DriverDocument(
          id: 3,
          type: DriverDocumentType.vehicleRegistration,
          status: DriverDocumentStatus.rejected,
          contentType: 'image/png',
        ),
      ],
    );
    final cubit = DocumentUploadCubit(repository);
    addTearDown(cubit.close);
    final photo = _CountingXFile(_pngBytes);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(pickPhoto: () async => photo),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Approved'), findsOneWidget);
    expect(find.text('Needs resubmission'), findsOneWidget);
    expect(find.text('Not submitted'), findsOneWidget);
    expect(find.text('Vehicle papers'), findsOneWidget);
    expect(find.text('Face photo'), findsOneWidget);

    await _tapChoosePhoto(tester);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsOneWidget,
    );

    final facePhoto = find.byKey(
      const ValueKey<String>('driver-document-type-face-photo'),
    );
    await tester.ensureVisible(facePhoto);
    await tester.tap(facePhoto);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsNothing,
    );
    expect(repository.uploadCount, 0);
  });

  testWidgets('rejects photos that are not JPEG or PNG', (tester) async {
    final cubit = DocumentUploadCubit(_FakeDocumentRepository());
    addTearDown(cubit.close);
    final photo = _CountingXFile(
      Uint8List.fromList(<int>[0x00, 0x00, 0x00, 0x18, 0x66, 0x74, 0x79, 0x70]),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(pickPhoto: () async => photo),
        ),
      ),
    );
    await tester.pumpAndSettle();
    await _tapChoosePhoto(tester);
    await tester.pumpAndSettle();

    expect(find.text('Choose a JPEG or PNG photo.'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsNothing,
    );
  });

  testWidgets('skeletonizes document types while loading summary', (
    tester,
  ) async {
    final completer = Completer<Result<DriverDocumentSummary, Failure>>();
    final cubit = DocumentUploadCubit(
      _FakeDocumentRepository(summaryCompleter: completer),
    );
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: const DocumentUploadPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.byType(LinearProgressIndicator), findsNothing);
    final loadingSkeleton = tester.widget<Skeletonizer>(
      find.byKey(const ValueKey<String>('driver-document-summary-skeleton')),
    );
    expect(loadingSkeleton.enabled, isTrue);

    completer.complete(
      Ok(DriverDocumentSummary.fromDocuments(const <DriverDocument>[])),
    );
    await tester.pumpAndSettle();

    final loadedSkeleton = tester.widget<Skeletonizer>(
      find.byKey(const ValueKey<String>('driver-document-summary-skeleton')),
    );
    expect(loadedSkeleton.enabled, isFalse);
  });

  testWidgets('takes the face photo with the camera only', (tester) async {
    final cubit = DocumentUploadCubit(_FakeDocumentRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: const DocumentUploadPage(),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('driver-document-choose-gallery')),
      findsOneWidget,
    );

    final facePhoto = find.byKey(
      const ValueKey<String>('driver-document-type-face-photo'),
    );
    await tester.ensureVisible(facePhoto);
    await tester.tap(facePhoto);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('driver-document-choose-gallery')),
      findsNothing,
    );
    expect(
      find.byKey(const ValueKey('driver-document-choose-photo')),
      findsOneWidget,
    );
    expect(find.textContaining('front camera'), findsOneWidget);
  });

  testWidgets('as a required step, back offers to sign out', (tester) async {
    final cubit = DocumentUploadCubit(_FakeDocumentRepository());
    addTearDown(cubit.close);
    var signedOut = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(
            onSignOut: () async => signedOut = true,
            onContinue: () {},
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Verify your account'), findsOneWidget);
    expect(
      find.byKey(const ValueKey('driver-documents-all-submitted')),
      findsNothing,
    );

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    expect(find.text('Sign out?'), findsOneWidget);
    await tester.tap(find.text('Sign out').last);
    await tester.pumpAndSettle();

    expect(signedOut, isTrue);
  });

  testWidgets('as a required step, continues once everything is submitted', (
    tester,
  ) async {
    final cubit = DocumentUploadCubit(
      _FakeDocumentRepository(
        documents: <DriverDocument>[
          for (final (index, type) in DriverDocumentType.values.indexed)
            DriverDocument(
              id: index + 1,
              type: type,
              status: DriverDocumentStatus.pending,
              contentType: 'image/jpeg',
            ),
        ],
      ),
    );
    addTearDown(cubit.close);
    var continued = false;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(
            onSignOut: () async {},
            onContinue: () => continued = true,
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('driver-documents-continue')));
    expect(continued, isTrue);
  });

  testWidgets(
    'displays the rejection reason and expiry notice for selected documents',
    (tester) async {
      final cubit = DocumentUploadCubit(
        _FakeDocumentRepository(
          documents: const <DriverDocument>[
            DriverDocument(
              id: 1,
              type: DriverDocumentType.driverLicense,
              status: DriverDocumentStatus.approved,
              contentType: 'image/jpeg',
              expiresOn: '2029-08-15',
            ),
            DriverDocument(
              id: 2,
              type: DriverDocumentType.vehicleRegistration,
              status: DriverDocumentStatus.rejected,
              contentType: 'image/jpeg',
              rejectionReason: 'Plate number does not match the vehicle',
            ),
          ],
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.main,
          home: BlocProvider.value(
            value: cubit,
            child: const DocumentUploadPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('Plate number does not match the vehicle'),
        findsOneWidget,
      );

      await tester.tap(
        find.byKey(const ValueKey<String>('driver-document-type-license')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Expires 2029-08-15'), findsOneWidget);
    },
  );

  testWidgets('allows clearing a selected draft photo', (tester) async {
    final cubit = DocumentUploadCubit(_FakeDocumentRepository());
    addTearDown(cubit.close);

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(
            pickPhoto: () async => _CountingXFile(_pngBytes),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    await _tapChoosePhoto(tester);
    await tester.pumpAndSettle();
    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsOneWidget,
    );

    final clearButton = find.byKey(
      const ValueKey<String>('driver-document-clear-photo'),
    );
    await tester.ensureVisible(clearButton);
    await tester.tap(clearButton);
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('driver-document-photo-preview')),
      findsNothing,
    );
  });
}

Future<void> _tapChoosePhoto(WidgetTester tester) async {
  final button = find.byKey(const ValueKey('driver-document-choose-photo'));
  await tester.ensureVisible(button);
  await tester.pumpAndSettle();
  await tester.tap(button);
}
