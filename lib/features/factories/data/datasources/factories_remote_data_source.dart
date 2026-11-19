import 'package:dio/dio.dart';
import '../../../../core/constants/api_endpoints.dart';
import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_response.dart';
import '../models/factory_dto.dart';

class FactoriesRemoteDataSource {
  FactoriesRemoteDataSource(this._dio);
  final Dio _dio;

  Future<List<FactoryDto>> getFactories() async {
    final response = await _dio.get(ApiEndpoints.factories);
    final apiResponse = ApiResponse<List<FactoryDto>>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => (json as List<dynamic>)
          .map((e) => FactoryDto.fromJson(e as Map<String, dynamic>))
          .toList(),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.factories);
    }
    if (apiResponse.data == null) {
      throw const ParseFailure('تعذر قراءة قائمة المصانع من الخادم.');
    }
    return apiResponse.data!;
  }

  Future<FactoryDto> getFactoryById(int id) async {
    final response = await _dio.get(ApiEndpoints.factoryById(id));
    final apiResponse = ApiResponse<FactoryDto>.fromJson(
      response.data as Map<String, dynamic>,
      (json) => FactoryDto.fromJson(json as Map<String, dynamic>),
    );
    if (!apiResponse.success) {
      throw apiFailure(apiResponse, ApiEndpoints.factoryById(id));
    }
    final data = apiResponse.data;
    if (data == null) {
      throw const NotFoundFailure();
    }
    return data;
  }
}
