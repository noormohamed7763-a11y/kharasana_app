import '../../../../core/utils/result.dart';
import '../../data/models/create_trip_dto.dart';
import '../../data/models/create_trips_batch_dto.dart';
import '../../data/models/trip_dto.dart';
import '../../data/models/update_trip_status_dto.dart';

abstract class TripsRepository {
  Future<Result<List<TripDto>>> getByOrder(int orderId);
  Future<Result<TripDto>> create(int orderId, CreateTripDto dto);
  Future<Result<List<TripDto>>> createBatch(
      int orderId, CreateTripsBatchDto dto);
  Future<Result<void>> updateStatus(int tripId, UpdateTripStatusDto dto);
  Future<Result<void>> softDelete(int tripId);
}
