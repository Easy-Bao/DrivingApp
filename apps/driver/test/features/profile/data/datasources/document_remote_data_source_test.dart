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

  test('reads a photo back through the private driver route', () async {
    final dio = _MockDio();
    when(() => dio.get<List<int>>(any(), options: any(named: 'options')))
        .thenAnswer(
          (_) async => Response<List<int>>(
            requestOptions: RequestOptions(),
            statusCode: 200,
            data: const <int>[1, 2, 3],
          ),
        );

    expect(await DocumentRemoteDataSourceImpl(dio).fetchContent(12), <int>[
      1,
      2,
      3,
    ]);
    final options =
        verify(
              () => dio.get<List<int>>(
                '/api/v1/drivers/me/documents/12/content',
                options: captureAny(named: 'options'),
              ),
            ).captured.single
            as Options;
    expect(options.responseType, ResponseType.bytes);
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
          'can_go_online': false,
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
    expect(summary.canGoOnline, isFalse);
    expect(
      summary.statusOf(DriverDocumentType.facePhoto),
      DriverDocumentStatus.pending,
    );
    expect(summary.latest, hasLength(1));
  });

  test(
    'parses rejection reasons and expiry dates from status responses',
    () async {
      final dio = _MockDio();
      final dataSource = DocumentRemoteDataSourceImpl(dio);
      when(() => dio.get<Map<String, dynamic>>(any())).thenAnswer(
        (_) async => Response<Map<String, dynamic>>(
          requestOptions: RequestOptions(
            path: '/api/v1/drivers/me/documents/status',
          ),
          statusCode: 200,
          data: const <String, dynamic>{
            'verified': false,
            'documents': <Map<String, dynamic>>[
              {
                'id': 10,
                'document_type': 'driver_license',
                'status': 'rejected',
                'content_type': 'image/jpeg',
                'rejection_reason': 'Photo is blurry or hard to read',
              },
              {
                'id': 11,
                'document_type': 'vehicle_registration',
                'status': 'approved',
                'content_type': 'image/png',
                'expires_on': '2027-08-15',
              },
            ],
          },
        ),
      );

      final summary = await dataSource.fetchStatus();

      expect(
        summary.latest[DriverDocumentType.driverLicense]?.rejectionReason,
        'Photo is blurry or hard to read',
      );
      expect(
        summary.latest[DriverDocumentType.vehicleRegistration]?.expiresOn,
        '2027-08-15',
      );
    },
  );
}
