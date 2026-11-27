import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/result.dart';
import '../../data/models/create_trip_dto.dart';
import '../../data/models/trip_dto.dart';
import '../../data/models/update_trip_status_dto.dart';

// حالة الـ Provider للرحلات
class TripsState {
  final List<TripDto> trips;
  final bool isLoading;
  final String? error;

  TripsState({
    this.trips = const [],
    this.isLoading = false,
    this.error,
  });

  TripsState copyWith({
    List<TripDto>? trips,
    bool? isLoading,
    String? error,
  }) {
    return TripsState(
      trips: trips ?? this.trips,
      isLoading: isLoading ?? this.isLoading,
      error: error,
    );
  }
}

class TripsController extends StateNotifier<TripsState> {
  final Ref ref;

  TripsController(this.ref) : super(TripsState());

  Future<void> fetchByOrder(int orderId) async {
    state = state.copyWith(isLoading: true, error: null);
    final repo = ref.read(tripsRepositoryProvider);
    final result = await repo.getByOrder(orderId);

    state = switch (result) {
      Success(data: final data) =>
        state.copyWith(trips: data, isLoading: false),
      Error(failure: final failure) =>
        state.copyWith(isLoading: false, error: failure.messageAr),
    };
  }

  Future<bool> create(int orderId, CreateTripDto dto) async {
    state = state.copyWith(isLoading: true);
    final repo = ref.read(tripsRepositoryProvider);
    final result = await repo.create(orderId, dto);

    switch (result) {
      case Success():
        await fetchByOrder(orderId);
        return true;
      case Error(failure: final failure):
        state = state.copyWith(isLoading: false, error: failure.messageAr);
    }
    state = state.copyWith(isLoading: false);
    return false;
  }

  Future<bool> updateStatus(
      int orderId, int tripId, UpdateTripStatusDto dto) async {
    state = state.copyWith(isLoading: true);
    final repo = ref.read(tripsRepositoryProvider);
    final result = await repo.updateStatus(tripId, dto);

    switch (result) {
      case Success():
        await fetchByOrder(orderId);
        return true;
      case Error(failure: final failure):
        state = state.copyWith(isLoading: false, error: failure.messageAr);
    }
    state = state.copyWith(isLoading: false);
    return false;
  }
}

final tripsControllerProvider =
    StateNotifierProvider.autoDispose<TripsController, TripsState>((ref) {
  return TripsController(ref);
});
