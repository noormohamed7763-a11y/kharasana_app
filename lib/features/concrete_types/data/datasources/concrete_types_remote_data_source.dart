import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../models/concrete_type_dto.dart';

class ConcreteTypesRemoteDataSource {
  ConcreteTypesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<ConcreteTypeDto>> getConcreteTypes() async {
    final response = await _dio.get(ApiEndpoints.concreteTypes);
    final responseData = response.data;
    if (responseData is! Map<String, dynamic>) {
      throw const ParseFailure('استجابة غير صالحة لأنواع الخرسانة من الخادم.');
    }

    final apiResponse = ApiResponse<List<ConcreteTypeDto>>.fromJson(
      responseData,
      (data) {
        List<dynamic> items;
        if (data is Map<String, dynamic> && data['items'] is List) {
          items = data['items'] as List<dynamic>;
        } else if (data is List) {
          items = data;
        } else {
          items = const [];
        }
        return items
            .whereType<Map<String, dynamic>>()
            .map(ConcreteTypeDto.fromJson)
            .toList();
      },
    );

    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.concreteTypes);
    }

    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة قائمة أنواع الخرسانة من الخادم.');
    }

    return apiResponse.data!;
  }
}
