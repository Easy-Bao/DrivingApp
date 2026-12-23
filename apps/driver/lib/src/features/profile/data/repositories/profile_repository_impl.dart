import 'package:core_domain/core_domain.dart';
import 'package:dio/dio.dart';
import 'package:driver/src/core/session/session_store.dart';
import 'package:driver/src/core/session/storage_keys.dart';
import 'package:driver/src/features/profile/data/datasources/profile_remote_data_source.dart';
import 'package:driver/src/features/profile/domain/entities/account_snapshot.dart';
import 'package:driver/src/features/profile/domain/repositories/profile_repository.dart';
import 'package:foundation/foundation.dart';

final class ProfileRepositoryImpl({
  required this._profileDataSource,
  required this._sessionService,
}) implements ProfileRepository {
  final ProfileRemoteDataSource _profileDataSource;
  final SessionStore _sessionService;

  @override
  Future<AccountSnapshot> getCachedAccount() async {
    final driverId = await _sessionService.readDriverId();
    if (driverId == null || driverId.isEmpty) return const AccountSnapshot();
    return _readAccount(driverId);
  }

  Future<AccountSnapshot> _readAccount(String driverId) async {
    final cached = await _sessionService.readProfile(driverId);
    return AccountSnapshot(
      name: SafeParse.toStringValue(cached[StorageKeys.driverName]),
      phone: SafeParse.toStringValue(cached[StorageKeys.driverPhone]),
      email: SafeParse.toStringValue(cached[StorageKeys.driverEmail]),
      vehicleType: SafeParse.toStringValue(cached[StorageKeys.vehicleType]),
      plateNumber: SafeParse.toStringValue(cached[StorageKeys.plateNumber]),
      ratingLabel: SafeParse.toStringValue(cached[StorageKeys.rating], '—'),
    );
  }

  @override
  Future<Result<AccountSnapshot, Failure>> refreshAccount() async {
    try {
      final driverId = await _sessionService.readDriverId() ?? '';
      if (driverId.isEmpty) {
        return const Err(CacheFailure('Driver ID is not registered.'));
      }
      final profileValues = await _profileDataSource.fetchProfile(driverId);
      final cached = await _readAccount(driverId);
      final profile = Profile.fromJson(profileValues);
      final ratingValue = profile.rating;
      final snapshot = AccountSnapshot(
        name: profile.name.isEmpty ? cached.name : profile.name,
        phone: profile.phone.isEmpty ? cached.phone : profile.phone,
        email: profile.email.isEmpty ? cached.email : profile.email,
        vehicleType: profile.vehicleType.isEmpty
            ? cached.vehicleType
            : profile.vehicleType,
        plateNumber: profile.plateNumber.isEmpty
            ? cached.plateNumber
            : profile.plateNumber,
        ratingLabel: ratingValue != null && ratingValue > 0
            ? ratingValue.toStringAsFixed(1)
            : cached.ratingLabel,
        totalTrips: cached.totalTrips,
        completedTrips: cached.completedTrips,
        lifetimeEarnings: cached.lifetimeEarnings,
        averageRating: cached.averageRating,
      );
      await _cacheAccount(driverId, snapshot);
      return Ok(snapshot);
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  @override
  Future<Result<AccountSnapshot, Failure>> updateAccount({
    required AccountSnapshot currentAccount,
    required String name,
    required String vehicleType,
    required String plateNumber,
  }) async {
    final normalizedName = name.trim();
    final normalizedVehicleType = vehicleType.trim();
    final normalizedPlateNumber = plateNumber.trim();
    final nameChanged = normalizedName != currentAccount.name.trim();
    final vehicleChanged =
        normalizedVehicleType != currentAccount.vehicleType.trim() ||
        normalizedPlateNumber != currentAccount.plateNumber.trim();

    if ((nameChanged && normalizedName.isEmpty) ||
        (vehicleChanged &&
            (normalizedVehicleType.isEmpty || normalizedPlateNumber.isEmpty))) {
      return const Err(ValidationFailure('Please verify your driver details.'));
    }
    if (!nameChanged && !vehicleChanged) return Ok(currentAccount);

    try {
      final driverId = await _sessionService.readDriverId();
      final response = await _profileDataSource.updateProfile(
        data: {
          if (nameChanged) 'name': normalizedName,
          if (normalizedVehicleType != currentAccount.vehicleType.trim())
            'vehicle_type': normalizedVehicleType,
          if (normalizedPlateNumber != currentAccount.plateNumber.trim())
            'plate_number': normalizedPlateNumber,
        },
      );
      final profile = Profile.fromJson(response);
      final updated = AccountSnapshot(
        name: profile.name.isEmpty ? normalizedName : profile.name,
        phone: profile.phone.isEmpty ? currentAccount.phone : profile.phone,
        email: profile.email.isEmpty ? currentAccount.email : profile.email,
        vehicleType: profile.vehicleType.isEmpty
            ? normalizedVehicleType
            : profile.vehicleType,
        plateNumber: profile.plateNumber.isEmpty
            ? normalizedPlateNumber
            : profile.plateNumber,
        ratingLabel: currentAccount.ratingLabel,
        totalTrips: currentAccount.totalTrips,
        completedTrips: currentAccount.completedTrips,
        lifetimeEarnings: currentAccount.lifetimeEarnings,
        averageRating: currentAccount.averageRating,
      );
      if (driverId != null && driverId.isNotEmpty) {
        await _cacheAccount(driverId, updated);
      }
      return Ok(updated);
    } catch (error) {
      return Err(_mapFailure(error));
    }
  }

  Future<void> _cacheAccount(String driverId, AccountSnapshot account) async {
    await _sessionService.saveProfile(driverId, {
      StorageKeys.driverName: account.name,
      StorageKeys.driverPhone: account.phone,
      StorageKeys.driverEmail: account.email,
      StorageKeys.vehicleType: account.vehicleType,
      StorageKeys.plateNumber: account.plateNumber,
      StorageKeys.rating: account.ratingLabel,
    });
  }
}

Failure _mapFailure(Object error) {
  if (error is DioException && error.response?.statusCode == 409) {
    return const BusinessRuleFailure(
      'Go offline before changing your registered vehicle information.',
    );
  }
  if (error is DioException && error.response?.statusCode == 403) {
    return const BusinessRuleFailure(
      'Your account is verified, so these details can no longer be changed.',
    );
  }
  return FailureMapper.fromException(
    error,
    serverMessage: 'Your driver account is temporarily unavailable.',
    validationMessage: 'Please verify your driver details.',
    networkMessage: 'Unable to refresh your account. Check your connection.',
    timeoutMessage: 'Driver account request timed out.',
    cacheMessage: 'Saved driver information is unavailable. Please try again.',
  );
}
