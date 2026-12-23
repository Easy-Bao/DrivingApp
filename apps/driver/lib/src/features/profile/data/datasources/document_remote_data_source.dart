import 'dart:typed_data';

import 'package:dio/dio.dart';

import 'package:driver/src/features/profile/domain/entities/driver_document.dart';

abstract interface class DocumentRemoteDataSource {
  Future<DriverDocument> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  });

  Future<DriverDocumentSummary> fetchStatus();

  Future<Uint8List> fetchContent(int documentId);
}

final class DocumentRemoteDataSourceImpl implements DocumentRemoteDataSource {
  const DocumentRemoteDataSourceImpl(this._dio);

  final Dio _dio;

  static String _path(List<String> segments) => Uri(
    pathSegments: <String>[
      '',
      'api',
      'v1',
      'drivers',
      'me',
      'documents',
      ...segments,
    ],
  ).toString();

  @override
  Future<DriverDocument> upload({
    required DriverDocumentType type,
    required List<int> bytes,
    required String contentType,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _path(<String>[type.apiValue]),
      data: FormData.fromMap(<String, dynamic>{
        'document': MultipartFile.fromBytes(
          bytes,
          filename: type.apiValue,
          contentType: DioMediaType.parse(contentType),
        ),
      }),
    );
    final document = DriverDocument.tryFromJson(
      response.data ?? const <String, dynamic>{},
    );
    if (document == null) {
      throw const FormatException('Unexpected driver document response');
    }
    return document;
  }

  @override
  Future<DriverDocumentSummary> fetchStatus() async {
    final response = await _dio.get<Map<String, dynamic>>(
      _path(const <String>['status']),
    );
    final items = response.data?['documents'];
    final verified = response.data?['verified'] == true;
    return DriverDocumentSummary.fromDocuments(
      <DriverDocument>[
        if (items is List)
          for (final item in items)
            if (item is Map<String, dynamic>) ?DriverDocument.tryFromJson(item),
      ],
      verified: verified,
      canGoOnline: response.data?['can_go_online'] as bool?,
    );
  }

  @override
  Future<Uint8List> fetchContent(int documentId) async {
    final response = await _dio.get<List<int>>(
      _path(<String>['$documentId', 'content']),
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const <int>[]);
  }
}
