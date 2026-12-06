import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:foundation/foundation.dart';
import 'package:mocktail/mocktail.dart';
import 'package:passenger/src/core/session/session_store.dart';
import 'package:passenger/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:passenger/src/features/profile/data/repositories/profile_repository_impl.dart';

class MockProfileRemoteDataSource extends Mock
    implements ProfileRemoteDataSource {}

class MockSecureSessionService extends Mock implements SessionStore {
  MockSecureSessionService() {
    when(() => readProfile(any())).thenAnswer((_) async => {});
    when(() => saveProfile(any(), any())).thenAnswer((_) async {});
  }
}

void main() {
  test('uploads a newly selected avatar as part of profile save', () async {
    final remoteDataSource = MockProfileRemoteDataSource();
    final sessionService = MockSecureSessionService();
    final avatarFile = File(
      '${Directory.systemTemp.path}/passenger-profile-test.png',
    );
    const avatarBytes = <int>[0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];
    await avatarFile.writeAsBytes(avatarBytes);
    addTearDown(() async {
      if (await avatarFile.exists()) await avatarFile.delete();
    });

    when(() => sessionService.readPassengerId()).thenAnswer((_) async => '42');
    when(
      () => remoteDataSource.uploadProfileAvatar(
        passengerId: any(named: 'passengerId'),
        bytes: any<List<int>>(named: 'bytes'),
        fileName: any(named: 'fileName'),
      ),
    ).thenAnswer((_) async {});
    when(
      () => remoteDataSource.updateProfile(
        passengerId: any(named: 'passengerId'),
        data: any<Map<String, dynamic>>(named: 'data'),
      ),
    ).thenAnswer(
      (_) async => const {
        'id': 7,
        'user_id': 42,
        'name': 'Updated Passenger',
        'phone': '+639170000001',
        'email': 'passenger@example.com',
        'gender': 'Female',
        'avatar_url': '/api/v1/passengers/42/avatar',
      },
    );

    final repository = ProfileRepositoryImpl(
      remoteDataSource: remoteDataSource,
      sessionService: sessionService,
    );
    final result = await repository.updateProfile(
      name: 'Updated Passenger',
      address: '',
      gender: 'Female',
      avatarPath: avatarFile.path,
    );

    result.fold((failure) => fail('profile save failed: ${failure.message}'), (
      profile,
    ) {
      expect(profile.avatarPath, isEmpty);
      expect(profile.avatar?.bytes, avatarBytes);
      expect(profile.avatarUrl, '/api/v1/passengers/42/avatar');
    });
    verify(
      () => remoteDataSource.uploadProfileAvatar(
        passengerId: '42',
        bytes: avatarBytes,
        fileName: 'passenger-profile-test.png',
      ),
    ).called(1);
    final updatePayload =
        verify(
              () => remoteDataSource.updateProfile(
                passengerId: '42',
                data: captureAny<Map<String, dynamic>>(named: 'data'),
              ),
            ).captured.single
            as Map<String, dynamic>;
    expect(updatePayload, {
      'name': 'Updated Passenger',
      'address': '',
      'gender': 'Female',
    });
  });

  test('shows the downloaded photo over a stale picked file path', () async {
    final remoteDataSource = MockProfileRemoteDataSource();
    final sessionService = MockSecureSessionService();
    when(() => sessionService.readPassengerId()).thenAnswer((_) async => '42');
    when(() => sessionService.readProfile('42')).thenAnswer(
      (_) async => {'name': 'Passenger', 'avatar_path': '/tmp/old-pick.png'},
    );
    when(() => remoteDataSource.fetchProfile('42')).thenAnswer(
      (_) async => const {
        'id': 1,
        'user_id': 42,
        'name': 'Passenger',
        'avatar_url': '/api/v1/passengers/42/avatar',
      },
    );
    when(() => remoteDataSource.fetchProfileAvatar('42'))
        .thenAnswer((_) async => const <int>[5, 6, 7]);

    final repository = ProfileRepositoryImpl(
      remoteDataSource: remoteDataSource,
      sessionService: sessionService,
    );
    final result = await repository.refreshProfile();

    result.fold(
      (failure) => fail('profile refresh failed: ${failure.message}'),
      (profile) {
        expect(profile.avatarPath, isEmpty);
        expect(profile.avatar?.bytes, const <int>[5, 6, 7]);
      },
    );
    final saved =
        verify(() => sessionService.saveProfile('42', captureAny()))
                .captured
                .single
            as Map<String, dynamic>;
    expect(saved.containsKey('avatar_path'), isFalse);
  });

  test(
    'keeps forbidden profile responses separate from session expiry',
    () async {
      final remoteDataSource = MockProfileRemoteDataSource();
      final sessionService = MockSecureSessionService();
      final request = RequestOptions(path: '/api/v1/passengers/42');

      when(() => sessionService.readPassengerId())
          .thenAnswer((_) async => '42');
      when(
        () => remoteDataSource.updateProfile(
          passengerId: '42',
          data: any<Map<String, dynamic>>(named: 'data'),
        ),
      ).thenThrow(
        DioException(
          requestOptions: request,
          response: Response<Object?>(requestOptions: request, statusCode: 403),
          type: DioExceptionType.badResponse,
        ),
      );

      final repository = ProfileRepositoryImpl(
        remoteDataSource: remoteDataSource,
        sessionService: sessionService,
      );
      final result = await repository.updateProfile(
        name: 'Passenger',
        address: '',
        gender: 'Female',
        avatarPath: '',
      );

      result.fold((failure) {
        expect(failure, isA<ServerFailure>());
        expect(failure, isNot(isA<AuthFailure>()));
        expect(
          failure.message,
          'You do not have permission to view or update your profile.',
        );
        expect((failure as ServerFailure).statusCode, 403);
      }, (_) => fail('Expected a permission failure.'));
    },
  );

  test('clears in-memory avatar data across passenger sessions and account switches', () async {
    final remoteDataSource = MockProfileRemoteDataSource();
    final sessionService = MockSecureSessionService();

    var activePassengerId = '42';
    when(() => sessionService.readPassengerId())
        .thenAnswer((_) async => activePassengerId);
    when(() => remoteDataSource.fetchProfile('42')).thenAnswer(
      (_) async => const {
        'id': 1,
        'user_id': 42,
        'name': 'Passenger A',
        'avatar_url': '/api/v1/passengers/42/avatar',
      },
    );
    when(() => remoteDataSource.fetchProfileAvatar('42'))
        .thenAnswer((_) async => const <int>[1, 2, 3, 4]);
    when(() => remoteDataSource.fetchProfile('99')).thenAnswer(
      (_) async => const {
        'id': 2,
        'user_id': 99,
        'name': 'Passenger B',
        'avatar_url': '/api/v1/passengers/99/avatar',
      },
    );
    when(() => remoteDataSource.fetchProfileAvatar('99'))
        .thenThrow(Exception('temporary avatar fetch error'));

    final repository = ProfileRepositoryImpl(
      remoteDataSource: remoteDataSource,
      sessionService: sessionService,
    );

    final firstResult = await repository.refreshProfile();
    expect(firstResult.isOk, isTrue);
    expect((await repository.getCachedProfile()).avatar, isNotNull);

    activePassengerId = '99';
    final secondResult = await repository.refreshProfile();
    switch (secondResult) {
      case Err(:final failure):
        fail('Expected second profile refresh to succeed: ${failure.message}');
      case Ok(:final value):
        expect(value.name, 'Passenger B');
        expect(value.avatar, isNull);
    }
    expect((await repository.getCachedProfile()).avatar, isNull);

    activePassengerId = '42';
    await repository.refreshProfile();
    expect((await repository.getCachedProfile()).avatar, isNotNull);
    repository.clearCachedProfile();
    expect((await repository.getCachedProfile()).avatar, isNull);
  });
}
