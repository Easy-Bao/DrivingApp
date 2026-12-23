import 'package:driver/src/features/profile/domain/entities/driver_document.dart';
import 'package:driver/src/features/profile/domain/repositories/document_repository.dart';
import 'package:driver/src/features/profile/presentation/bloc/photo/vehicle_photo_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class VehiclePhotoCubit extends Cubit<VehiclePhotoState> {
  VehiclePhotoCubit(this._repository) : super(const VehiclePhotoState());

  final DocumentRepository _repository;

  Future<void> load() async {
    final summary = (await _repository.fetchSummary()).fold(
      (_) => null,
      (summary) => summary,
    );
    if (isClosed || summary == null) return;
    const type = DriverDocumentType.vehiclePhoto;
    final document = summary.latest[type];
    if (document == null || summary.needsPhoto(type)) {
      return emit(const VehiclePhotoState(isNeeded: true));
    }
    final content = await _repository.fetchContent(document.id);
    if (isClosed) return;
    content.fold((_) {}, (photo) => emit(VehiclePhotoState(photo: photo)));
  }
}
