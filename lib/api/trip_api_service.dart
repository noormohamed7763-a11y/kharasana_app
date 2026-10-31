import 'dart:convert';
import 'package:http/http.dart' as http;
import '../features/trips/data/models/trip_dto.dart';
import '../features/trips/data/models/create_trip_dto.dart';
import '../features/trips/data/models/create_trips_batch_dto.dart';
import '../features/trips/data/models/update_trip_status_dto.dart';

class TripApiService {
  final String baseUrl;

  TripApiService(this.baseUrl);

  Future<List<TripDto>?> getByOrder(int orderId, String token) async {
    try {
      final response = await http.get(
        Uri.parse('$baseUrl/api/Trips/orders/$orderId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((item) => TripDto.fromJson(item)).toList();
      }
      return null;
    } catch (e) {
      print('Error getting trips: $e');
      return null;
    }
  }

  Future<TripDto?> create(int orderId, CreateTripDto dto, String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/Trips/orders/$orderId/trips'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(dto.toJson()),
      );

      if (response.statusCode == 201 || response.statusCode == 200) {
        return TripDto.fromJson(json.decode(response.body));
      }
      return null;
    } catch (e) {
      print('Error creating trip: $e');
      return null;
    }
  }

  Future<List<TripDto>?> createBatch(int orderId, CreateTripsBatchDto dto, String token) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/Trips/orders/$orderId/trips/batch'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(dto.toJson()),
      );

      if (response.statusCode == 200) {
        final List<dynamic> data = json.decode(response.body);
        return data.map((item) => TripDto.fromJson(item)).toList();
      }
      return null;
    } catch (e) {
      print('Error creating batch trips: $e');
      return null;
    }
  }

  Future<bool> updateStatus(int tripId, UpdateTripStatusDto dto, String token) async {
    try {
      final response = await http.patch(
        Uri.parse('$baseUrl/api/Trips/$tripId/status'),
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer $token',
        },
        body: json.encode(dto.toJson()),
      );

      return response.statusCode == 200;
    } catch (e) {
      print('Error updating trip status: $e');
      return false;
    }
  }

  Future<bool> softDelete(int tripId, String token) async {
    try {
      final response = await http.delete(
        Uri.parse('$baseUrl/api/Trips/$tripId'),
        headers: {
          'Authorization': 'Bearer $token',
        },
      );

      return response.statusCode == 204;
    } catch (e) {
      print('Error deleting trip: $e');
      return false;
    }
  }
}
