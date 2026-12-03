import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../models/create_trip_dto.dart';
import '../models/create_trips_batch_dto.dart';
import '../models/trip_dto.dart';
import '../models/update_trip_status_dto.dart';

class TripsRemoteDataSource {
  TripsRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<TripDto>> getByOrder(int orderId) async {
    final response = await _dio.get(ApiEndpoints.tripsByOrder(orderId));
    final apiResponse = ApiResponse<List<TripDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => (json as List<dynamic>)
          .map((item) => TripDto.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.tripsByOrder(orderId));
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة بيانات الرحلات من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<TripDto> create(int orderId, CreateTripDto dto) async {
    final response = await _dio.post(
      ApiEndpoints.createTrip(orderId),
      data: dto.toJson(),
    );
    final apiResponse = ApiResponse<TripDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => TripDto.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.createTrip(orderId));
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة بيانات الرحلة المنشأة من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<List<TripDto>> createBatch(
      int orderId, CreateTripsBatchDto dto) async {
    final response = await _dio.post(
      ApiEndpoints.createTripsBatch(orderId),
      data: dto.toJson(),
    );
    final apiResponse = ApiResponse<List<TripDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => (json as List<dynamic>)
          .map((item) => TripDto.fromJson(item as Map<String, dynamic>))
          .toList(),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.createTripsBatch(orderId));
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة بيانات الرحلات المجمعة من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<void> updateStatus(int tripId, UpdateTripStatusDto dto) async {
    final response = await _dio.patch(
      ApiEndpoints.tripStatus(tripId),
      data: dto.toJson(),
    );
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, ApiEndpoints.tripStatus(tripId));
      }
    }
  }

  Future<void> softDelete(int tripId) async {
    final response = await _dio.delete(ApiEndpoints.tripById(tripId));
    if (response.data is Map<String, dynamic>) {
      final apiResponse = ApiResponse<dynamic>.fromJson(
        response.data as Map<String, dynamic>,
        (json) => json,
      );
      if (!apiResponse.success) {
        throw apiFailure(apiResponse, ApiEndpoints.tripById(tripId));
      }
    }
  }
}
