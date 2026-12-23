import 'dart:typed_data';

import 'package:dio/dio.dart';

abstract interface class CreditsRemoteDataSource {
  Future<Map<String, dynamic>> fetchSummary();

  Future<Map<String, dynamic>> fetchEntries({int? before, int limit});

  Future<Map<String, dynamic>> fetchTopUps({int limit});

  Future<Map<String, dynamic>> fetchPaymentDetails();

  Future<Uint8List> fetchPaymentQRCode();

  Future<Map<String, dynamic>> requestTopUp({
    required int amount,
    required String payerReference,
    required Uint8List proof,
    required String proofContentType,
    required String idempotencyKey,
  });
}

class CreditsRemoteDataSourceImpl(this._dio)
    implements CreditsRemoteDataSource {
  static const _basePath = '/api/v1/drivers/me/credits';

  final Dio _dio;

  @override
  Future<Map<String, dynamic>> fetchSummary() async {
    final response = await _dio.get<Map<String, dynamic>>(_basePath);
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> fetchEntries({
    int? before,
    int limit = 20,
  }) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_basePath/entries',
      queryParameters: {'limit': limit, 'before': ?before},
    );
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> fetchTopUps({int limit = 10}) async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_basePath/top-ups',
      queryParameters: {'limit': limit},
    );
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Map<String, dynamic>> fetchPaymentDetails() async {
    final response = await _dio.get<Map<String, dynamic>>(
      '$_basePath/payment-details',
    );
    return response.data ?? const <String, dynamic>{};
  }

  @override
  Future<Uint8List> fetchPaymentQRCode() async {
    final response = await _dio.get<List<int>>(
      '$_basePath/payment-details/qr',
      options: Options(responseType: ResponseType.bytes),
    );
    return Uint8List.fromList(response.data ?? const <int>[]);
  }

  @override
  Future<Map<String, dynamic>> requestTopUp({
    required int amount,
    required String payerReference,
    required Uint8List proof,
    required String proofContentType,
    required String idempotencyKey,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '$_basePath/top-ups',
      data: FormData.fromMap(<String, dynamic>{
        'amount': '$amount',
        'payer_reference': payerReference,
        'proof': MultipartFile.fromBytes(
          proof,
          filename: proofContentType == 'image/png' ? 'proof.png' : 'proof.jpg',
          contentType: DioMediaType.parse(proofContentType),
        ),
      }),
      options: Options(headers: {'Idempotency-Key': idempotencyKey}),
    );
    return response.data ?? const <String, dynamic>{};
  }
}
