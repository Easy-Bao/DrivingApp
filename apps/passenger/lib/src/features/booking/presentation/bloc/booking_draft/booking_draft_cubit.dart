import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';
import 'package:passenger/src/features/booking/domain/entities/booking_draft.dart';

part 'booking_draft_cubit.freezed.dart';

@freezed
abstract class BookingDraftState with _$BookingDraftState {
  const factory BookingDraftState({BookingDraft? draft}) = _BookingDraftState;
}

class BookingDraftCubit() extends Cubit<BookingDraftState> {
  this : super(const BookingDraftState());

  void save(BookingDraft draft) {
    emit(BookingDraftState(draft: draft));
  }

  void clear() {
    emit(const BookingDraftState());
  }
}
