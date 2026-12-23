import 'dart:async';
import 'dart:io';

import 'package:design_system/design_system.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/document_upload/document_upload_cubit.dart';
import 'package:driver/src/features/profile/presentation/controllers/face_camera.dart';
import 'package:driver/src/features/profile/presentation/pages/document_upload_page.dart';
import 'package:flutter/services.dart';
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
    this.verified = false,
    this.uploadFailure,
  });

  final List<DriverDocument> documents;
  final Completer<Result<DriverDocumentSummary, Failure>>? summaryCompleter;
  final bool verified;
  final Failure? uploadFailure;
  final List<DriverDocumentType> uploads = [];
  final List<int> openedPhotos = [];
  Failure? photoFailure;

  @override
  Future<Result<Uint8List, Failure>> fetchContent(int documentId) async {
    openedPhotos.add(documentId);
    if (photoFailure case final failure?) return Err(failure);
    return Ok(_pngBytes);
  }

  @override
  Future<Result<DriverDocumentSummary, Failure>> fetchSummary() async =>
      summaryCompleter?.future ??
      Ok(DriverDocumentSummary.fromDocuments(documents, verified: verified));

  @override
  Future<Result<DriverDocument, Failure>> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) async {
    if (uploadFailure case final failure?) return Err(failure);
    uploads.add(type);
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

DriverDocument _document(
  DriverDocumentType type,
  DriverDocumentStatus status, {
  String rejectionReason = '',
  String? expiresOn,
}) => DriverDocument(
  id: type.index + 1,
  type: type,
  status: status,
  contentType: 'image/jpeg',
  rejectionReason: rejectionReason,
  expiresOn: expiresOn,
);

final _license = find.byKey(
  const ValueKey<String>('driver-document-type-license'),
);
final _papers = find.byKey(
  const ValueKey<String>('driver-document-type-registration'),
);
final _facePhoto = find.byKey(
  const ValueKey<String>('driver-document-type-face-photo'),
);
final _next = find.byKey(const ValueKey('driver-documents-next'));
final _continue = find.byKey(const ValueKey('driver-documents-continue'));
final _takePhoto = find.byKey(const ValueKey('driver-document-choose-photo'));
final _gallery = find.byKey(const ValueKey('driver-document-choose-gallery'));
final _send = find.byKey(const ValueKey('driver-document-submit'));
final _preview = find.byKey(const ValueKey('driver-document-photo-preview'));

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

void main() {
  Future<void> pumpPage(
    WidgetTester tester,
    _FakeDocumentRepository repository, {
    Future<XFile?> Function()? pickPhoto,
    Future<void> Function()? onSignOut,
    VoidCallback? onContinue,
    bool settle = true,
  }) async {
    final cubit = DocumentUploadCubit(repository);
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.main,
        home: BlocProvider.value(
          value: cubit,
          child: DocumentUploadPage(
            pickPhoto: pickPhoto,
            onSignOut: onSignOut,
            onContinue: onContinue,
          ),
        ),
      ),
    );
    settle ? await tester.pumpAndSettle() : await tester.pump();
  }

  testWidgets('deletes the picker copy before the photo is sent', (
    tester,
  ) async {
    final directory = Directory.systemTemp.createTempSync();
    addTearDown(() => directory.deleteSync(recursive: true));
    final photo = File('${directory.path}/license.png')
      ..writeAsBytesSync(_pngBytes);
    final repository = _FakeDocumentRepository();
    await pumpPage(
      tester,
      repository,
      pickPhoto: () async => XFile(photo.path),
    );
    await _tap(tester, _license);
    await tester.ensureVisible(_takePhoto);
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(_takePhoto);
      for (var attempt = 0; attempt < 20 && photo.existsSync(); attempt++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pumpAndSettle();

    expect(photo.existsSync(), isFalse);
    expect(_preview, findsOneWidget);
    expect(repository.uploads, isEmpty);
  });

  group('face photo', () {
    void answerCamera(Object? Function() answer) {
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(FaceCamera.channel, (call) async {
        expect(call.method, 'takePhoto');
        return answer();
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(FaceCamera.channel, null),
      );
    }

    testWidgets('comes from the guided camera and can be sent', (tester) async {
      final directory = Directory.systemTemp.createTempSync();
      addTearDown(() => directory.deleteSync(recursive: true));
      final photo = File('${directory.path}/face.png')
        ..writeAsBytesSync(_pngBytes);
      answerCamera(() => photo.path);
      final repository = _FakeDocumentRepository();
      await pumpPage(tester, repository);
      await _tap(tester, _facePhoto);
      await tester.ensureVisible(_takePhoto);
      await tester.pumpAndSettle();
      await tester.runAsync(() async {
        await tester.tap(_takePhoto);
        for (var attempt = 0; attempt < 20; attempt++) {
          await tester.pump();
          await Future<void>.delayed(const Duration(milliseconds: 10));
          if (_preview.evaluate().isNotEmpty) break;
        }
      });
      await tester.pumpAndSettle();
      expect(_preview, findsOneWidget);

      await _tap(tester, _send);
      expect(repository.uploads, [DriverDocumentType.facePhoto]);
    });

    testWidgets('closing the camera changes nothing', (tester) async {
      answerCamera(() => null);
      await pumpPage(tester, _FakeDocumentRepository());
      await _tap(tester, _facePhoto);
      await _tap(tester, _takePhoto);

      expect(_preview, findsNothing);
      expect(
        find.byKey(const ValueKey('driver-document-upload-error')),
        findsNothing,
      );
    });

    testWidgets('a camera problem is explained', (tester) async {
      answerCamera(() => throw PlatformException(code: 'busy'));
      await pumpPage(tester, _FakeDocumentRepository());
      await _tap(tester, _facePhoto);
      await _tap(tester, _takePhoto);

      expect(
        find.text('The camera could not take your photo. Try again.'),
        findsOneWidget,
      );
    });
  });

  testWidgets('previews a photo, sends it and moves to the next document', (
    tester,
  ) async {
    final repository = _FakeDocumentRepository();
    final photo = _CountingXFile(_pngBytes);
    await pumpPage(tester, repository, pickPhoto: () async => photo);
    expect(find.text('0 of 4 sent'), findsOneWidget);
    expect(find.text('Add driver license'), findsOneWidget);

    await _tap(tester, _next);
    expect(_send, findsNothing);
    await _tap(tester, _takePhoto);
    expect(_preview, findsOneWidget);
    expect(find.text('Take again'), findsOneWidget);
    expect(repository.uploads, isEmpty);

    await _tap(tester, _send);
    expect(repository.uploads, [DriverDocumentType.driverLicense]);
    expect(photo.readCount, 1);
    expect(find.text('1 of 4 sent'), findsOneWidget);
    expect(find.text('In review'), findsOneWidget);
    expect(find.text('Add vehicle papers'), findsOneWidget);
  });

  testWidgets('keeps the photo and explains why it was refused', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _FakeDocumentRepository(
        uploadFailure: const ValidationFailure('Take it again.'),
      ),
      pickPhoto: () async => _CountingXFile(_pngBytes),
    );
    await _tap(tester, _license);
    await _tap(tester, _takePhoto);
    await _tap(tester, _send);

    expect(find.text('Take it again.'), findsOneWidget);
    expect(_preview, findsOneWidget);
    expect(_send, findsOneWidget);
  });

  testWidgets('leaving a document discards its photo', (tester) async {
    final repository = _FakeDocumentRepository();
    await pumpPage(
      tester,
      repository,
      pickPhoto: () async => _CountingXFile(_pngBytes),
    );
    await _tap(tester, _license);
    await _tap(tester, _takePhoto);
    expect(_preview, findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('0 of 4 sent'), findsOneWidget);
    await _tap(tester, _papers);

    expect(_preview, findsNothing);
    expect(repository.uploads, isEmpty);
  });

  testWidgets('shows the state of each document and what to fix', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _FakeDocumentRepository(
        documents: [
          _document(
            DriverDocumentType.driverLicense,
            DriverDocumentStatus.approved,
            expiresOn: '2099-08-15',
          ),
          _document(
            DriverDocumentType.driverLicense,
            DriverDocumentStatus.rejected,
          ),
          _document(
            DriverDocumentType.vehicleRegistration,
            DriverDocumentStatus.rejected,
            rejectionReason: 'Plate number does not match the vehicle',
          ),
        ],
      ),
    );

    expect(find.text('Approved until 2099-08-15'), findsOneWidget);
    expect(find.text('Needs a new photo'), findsOneWidget);
    expect(
      find.text('Plate number does not match the vehicle'),
      findsOneWidget,
    );
    expect(find.text('Not sent yet'), findsNWidgets(2));
    expect(find.text('1 of 4 sent'), findsOneWidget);
    expect(find.text('Add vehicle papers'), findsOneWidget);

    await _tap(tester, _papers);
    expect(
      find.text('Plate number does not match the vehicle'),
      findsOneWidget,
    );
  });

  group('a document that was already sent', () {
    DriverDocument license({String contentType = 'image/jpeg'}) =>
        DriverDocument(
          id: 7,
          type: DriverDocumentType.driverLicense,
          status: DriverDocumentStatus.pending,
          contentType: contentType,
        );
    final sentPhoto = find.byKey(const ValueKey('driver-document-sent-photo'));
    final emptyFrame = find.byKey(
      const ValueKey('driver-document-empty-preview'),
    );

    testWidgets('shows its photo and does not open the camera on tap', (
      tester,
    ) async {
      var opened = 0;
      final repository = _FakeDocumentRepository(documents: [license()]);
      await pumpPage(
        tester,
        repository,
        pickPhoto: () async {
          opened++;
          return null;
        },
      );
      await _tap(tester, _license);

      expect(repository.openedPhotos, [7]);
      expect(find.textContaining('1–3 days'), findsOneWidget);
      expect(sentPhoto, findsOneWidget);
      expect(emptyFrame, findsNothing);
      await _tap(tester, sentPhoto);
      expect(opened, 0);

      expect(find.text('Take a new photo'), findsOneWidget);
      await _tap(tester, _takePhoto);
      expect(opened, 1);
    });

    testWidgets('can load its photo again after a failure', (tester) async {
      final repository = _FakeDocumentRepository(documents: [license()])
        ..photoFailure = const NetworkFailure('Offline');
      await pumpPage(tester, repository);
      await _tap(tester, _license);
      expect(find.text('Your photo could not be loaded.'), findsOneWidget);

      repository.photoFailure = null;
      await _tap(
        tester,
        find.byKey(const ValueKey('driver-document-sent-photo-retry')),
      );
      expect(sentPhoto, findsOneWidget);
    });

    testWidgets('says when it was a PDF', (tester) async {
      final repository = _FakeDocumentRepository(
        documents: [license(contentType: 'application/pdf')],
      );
      await pumpPage(tester, repository);
      await _tap(tester, _license);

      expect(find.text('You sent a PDF file.'), findsOneWidget);
      expect(repository.openedPhotos, isEmpty);
    });
  });

  testWidgets('asks for a new photo when an approved document expired', (
    tester,
  ) async {
    await pumpPage(
      tester,
      _FakeDocumentRepository(
        verified: true,
        documents: [
          for (final type in DriverDocumentType.values)
            _document(
              type,
              DriverDocumentStatus.approved,
              expiresOn: type == DriverDocumentType.driverLicense
                  ? '2020-01-31'
                  : null,
            ),
        ],
      ),
    );

    expect(find.text('Expired 2020-01-31'), findsOneWidget);
    expect(find.text('A document needs your attention'), findsOneWidget);
    expect(find.text('Add driver license'), findsOneWidget);
  });

  testWidgets('an approved document of a verified driver stays as it is', (
    tester,
  ) async {
    final soon = DateTime.now().toUtc().add(const Duration(days: 7));
    await pumpPage(
      tester,
      _FakeDocumentRepository(
        verified: true,
        documents: [
          for (final type in DriverDocumentType.values)
            _document(
              type,
              DriverDocumentStatus.approved,
              expiresOn: type == DriverDocumentType.driverLicense
                  ? soon.toIso8601String().split('T').first
                  : null,
            ),
        ],
      ),
    );

    await _tap(tester, _papers);
    expect(
      find.text('Your vehicle papers can no longer be changed.'),
      findsOneWidget,
    );
    expect(_takePhoto, findsNothing);
    expect(_gallery, findsNothing);

    await tester.tap(find.byTooltip('Back'));
    await tester.pumpAndSettle();
    await _tap(tester, _license);
    expect(find.text('Expiring soon'), findsOneWidget);
    expect(_takePhoto, findsOneWidget);
  });

  testWidgets('rejects photos that are not JPEG or PNG', (tester) async {
    await pumpPage(
      tester,
      _FakeDocumentRepository(),
      pickPhoto: () async => _CountingXFile(
        Uint8List.fromList(<int>[0, 0, 0, 0x18, 0x66, 0x74, 0x79, 0x70]),
      ),
    );
    await _tap(tester, _license);
    await _tap(tester, _takePhoto);

    expect(find.text('Choose a JPEG or PNG photo.'), findsOneWidget);
    expect(_preview, findsNothing);
  });

  testWidgets('shows a skeleton until the documents load', (tester) async {
    final completer = Completer<Result<DriverDocumentSummary, Failure>>();
    await pumpPage(
      tester,
      _FakeDocumentRepository(summaryCompleter: completer),
      settle: false,
    );
    Skeletonizer skeleton() => tester.widget<Skeletonizer>(
      find.byKey(const ValueKey<String>('driver-document-summary-skeleton')),
    );
    expect(skeleton().enabled, isTrue);
    expect(_next, findsNothing);

    completer.complete(
      Ok(DriverDocumentSummary.fromDocuments(const <DriverDocument>[])),
    );
    await tester.pumpAndSettle();

    expect(skeleton().enabled, isFalse);
    expect(_next, findsOneWidget);
  });

  testWidgets('takes the face photo with the camera only', (tester) async {
    await pumpPage(tester, _FakeDocumentRepository());
    await _tap(tester, _license);
    expect(_gallery, findsOneWidget);
    await _tap(tester, find.byTooltip('Back'));

    await _tap(tester, _facePhoto);
    expect(_gallery, findsNothing);
    expect(_takePhoto, findsOneWidget);
    expect(find.textContaining('front camera'), findsOneWidget);
  });

  testWidgets('as a required step, back offers to sign out', (tester) async {
    var signedOut = false;
    await pumpPage(
      tester,
      _FakeDocumentRepository(),
      onSignOut: () async => signedOut = true,
      onContinue: () {},
    );
    expect(find.text('Verify your account'), findsOneWidget);
    expect(_continue, findsNothing);

    await _tap(tester, _license);
    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Sign out?'), findsNothing);

    await _tap(tester, find.byTooltip('Back'));
    expect(find.text('Sign out?'), findsOneWidget);
    await _tap(tester, find.text('Sign out').last);

    expect(signedOut, isTrue);
  });

  testWidgets('as a required step, continues once everything is sent', (
    tester,
  ) async {
    var continued = false;
    await pumpPage(
      tester,
      _FakeDocumentRepository(
        documents: [
          for (final type in DriverDocumentType.values)
            _document(type, DriverDocumentStatus.pending),
        ],
      ),
      onSignOut: () async {},
      onContinue: () => continued = true,
    );
    expect(find.text('4 of 4 sent'), findsOneWidget);
    expect(find.text('We’re checking your documents'), findsOneWidget);
    expect(find.textContaining('1–3 days'), findsOneWidget);

    await _tap(tester, _continue);
    expect(continued, isTrue);
  });

  testWidgets('fits a small screen with large text', (tester) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    tester.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(tester.view.reset);
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);

    await pumpPage(
      tester,
      _FakeDocumentRepository(),
      pickPhoto: () async => _CountingXFile(_pngBytes),
    );
    await _tap(tester, _papers);
    await _tap(tester, _takePhoto);

    expect(_send, findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
