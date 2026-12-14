import 'package:dio/dio.dart';
import 'package:driver/src/features/profile/data/datasources/document_remote_data_source.dart';
import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

class _MockDio extends Mock implements Dio {}

void main() {
  test('uploads documents through the canonical driver route', () async {
    final dio = _MockDio();
    final dataSource = DocumentRemoteDataSourceImpl(dio);
    when(
      () => dio.post<Map<String, dynamic>>(
        any(),
        data: any<dynamic>(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(path: '/api/v1/drivers/me/documents'),
        statusCode: 201,
        data: const <String, dynamic>{
          'id': 12,
          'document_type': 'driver_license',
          'status': 'pending',
          'content_type': 'application/pdf',
        },
      ),
    );
    final bytes = <int>[37, 80, 68, 70];

    final result = await dataSource.upload(
      type: DriverDocumentType.driverLicense,
      bytes: bytes,
      contentType: 'application/pdf',
    );

    expect(result.id, 12);
    final captured =
        verify(
              () => dio.post<Map<String, dynamic>>(
                '/api/v1/drivers/me/documents/driver_license',
                data: captureAny(named: 'data'),
              ),
            ).captured.single
            as FormData;
    expect(captured.files, hasLength(1));
    expect(captured.files.single.key, 'document');
    expect(captured.files.single.value.length, bytes.length);
    expect(
      captured.files.single.value.contentType.toString(),
      'application/pdf',
    );
  });

  test('reads verification and skips retired document types', () async {
    final dio = _MockDio();
    final dataSource = DocumentRemoteDataSourceImpl(dio);
    when(() => dio.get<Map<String, dynamic>>(any())).thenAnswer(
      (_) async => Response<Map<String, dynamic>>(
        requestOptions: RequestOptions(
          path: '/api/v1/drivers/me/documents/status',
        ),
        statusCode: 200,
        data: const <String, dynamic>{
          'verified': true,
          'documents': <Map<String, dynamic>>[
            {'id': 1, 'document_type': 'face_photo', 'status': 'pending'},
            {
              'id': 2,
              'document_type': 'vehicle_insurance',
              'status': 'approved',
            },
          ],
        },
      ),
    );

    final summary = await dataSource.fetchStatus();

    expect(summary.verified, isTrue);
    expect(
      summary.statusOf(DriverDocumentType.facePhoto),
      DriverDocumentStatus.pending,
    );
    expect(summary.latest, hasLength(1));
  });
}
