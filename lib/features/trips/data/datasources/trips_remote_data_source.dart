import 'package:dio/dio.dart';
import '../../../../core/network/api_response.dart';
import '../models/create_trip_dto.dart';
import '../models/create_trips_batch_dto.dart';
import '../models/trip_dto.dart';
import '../models/update_trip_status_dto.dart';

class TripsRemoteDataSource {
  TripsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<TripDto>> getByOrder(int orderId) async {
    final response = await _dio.get('/api/Trips/orders/$orderId');
    final apiResponse = ApiResponse<List<TripDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => (json as List<dynamic>)
          .map((item) => TripDto.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
    if (!apiResponse.success) {
      throw Exception(apiResponse.message);
    }
    return apiResponse.data ?? [];
  }

  Future<TripDto> create(int orderId, CreateTripDto dto) async {
    final response = await _dio.post(
      '/api/Trips/orders/$orderId/trips',
      data: dto.toJson(),
    );
    final apiResponse = ApiResponse<TripDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => TripDto.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success) {
      throw Exception(apiResponse.message);
    }
    return apiResponse.data!;
  }

  Future<List<TripDto>> createBatch(int orderId, CreateTripsBatchDto dto) async {
    final response = await _dio.post(
      '/api/Trips/orders/$orderId/trips/batch',
      data: dto.toJson(),
    );
    final apiResponse = ApiResponse<List<TripDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => (json as List<dynamic>)
          .map((item) => TripDto.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
    if (!apiResponse.success) {
      throw Exception(apiResponse.message);
    }
    return apiResponse.data ?? [];
  }

  Future<void> updateStatus(int tripId, UpdateTripStatusDto dto) async {
    await _dio.patch(
      '/api/Trips/$tripId/status',
      data: dto.toJson(),
    );
  }

  Future<void> softDelete(int tripId) async {
    await _dio.delete('/api/Trips/$tripId');
  }
}
