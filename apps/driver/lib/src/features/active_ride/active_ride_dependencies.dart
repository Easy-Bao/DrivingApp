import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';

final class ActiveRideDependencies {
  ActiveRideDependencies({
    required this._rideRepository,
    required this._readVehicleType,
  });

  final RideRepository Function() _rideRepository;
  final Future<String?> Function() _readVehicleType;

  LiveMapBloc createLiveMapBloc() => LiveMapBloc(
    rideRepository: _rideRepository(),
    readVehicleType: _readVehicleType,
  );
}
