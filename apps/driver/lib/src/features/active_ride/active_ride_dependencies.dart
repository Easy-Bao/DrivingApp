import 'package:driver/src/features/active_ride/domain/repositories/ride_repository.dart';
import 'package:driver/src/features/active_ride/presentation/bloc/live_map/live_map_bloc.dart';

final class ActiveRideDependencies {
  ActiveRideDependencies({required this._rideRepository});

  final RideRepository Function() _rideRepository;

  LiveMapBloc createLiveMapBloc() =>
      LiveMapBloc(rideRepository: _rideRepository());
}
