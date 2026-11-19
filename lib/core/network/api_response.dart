import 'package:dio/dio.dart';

class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;

  ApiResponse({
    required this.success,
    required this.message,
    this.data,
  });

  factory ApiResponse.fromJson(
    Map<String, dynamic> json,
    T Function(dynamic json) fromJsonT,
  ) {
    final rawData = json['data'];
    return ApiResponse<T>(
      success: json['success'] as bool? ?? false,
      message: json['message'] as String? ?? '',
      data: rawData != null ? fromJsonT(rawData) : null,
    );
  }
}

class PagedResult<T> {
  final List<T> items;
  final int pageNumber;
  final int pageSize;
  final int totalCount;
  final int totalPages;
  final bool isStale;

  PagedResult({
    required this.items,
    required this.pageNumber,
    required this.pageSize,
    required this.totalCount,
    required this.totalPages,
    this.isStale = false,
  });

  factory PagedResult.fromJson(
    Map<String, dynamic> json,
    T Function(Map<String, dynamic> json) fromJsonT,
  ) {
    final rawItems = json['items'] as List<dynamic>? ?? [];
    return PagedResult<T>(
      items: rawItems.map((e) => fromJsonT(e as Map<String, dynamic>)).toList(),
      pageNumber: json['pageNumber'] as int? ?? 1,
      pageSize: json['pageSize'] as int? ?? 20,
      totalCount: json['totalCount'] as int? ?? 0,
      totalPages: json['totalPages'] as int? ?? 1,
      isStale: json['isStale'] as bool? ?? false,
    );
  }

  bool get hasNextPage => pageNumber < totalPages;
  bool get isEmpty => items.isEmpty;

  PagedResult<T> copyWith({bool? isStale}) {
    return PagedResult<T>(
      items: items,
      pageNumber: pageNumber,
      pageSize: pageSize,
      totalCount: totalCount,
      totalPages: totalPages,
      isStale: isStale ?? this.isStale,
    );
  }
}

/// يُرمى عند فشل `success` في استجابة الـ API.
///
/// كلا مصادر البيانات (Auth، Orders، Users) تكرر نفس الكود لبناء DioException
/// من `ApiResponse` الفاشل: path=path، وmessage=message، وstatusCode=400.
/// الـ `mapDioError` في `dio_client.dart` يحوّل 400 إلى [ValidationFailure]
/// مع messageAr من الخادم. إخراج هذا إلى دالة واحدة يُقلّل 4 مرات × 10 أسطر = 40
/// سطراً، ويضمن تغيّرات Future في place واحد.
DioException apiFailure(
  ApiResponse<dynamic> response,
  String path,
) {
  return DioException(
    requestOptions: RequestOptions(path: path),
    response: Response(
      requestOptions: RequestOptions(path: path),
      data: {'message': response.message},
      statusCode: 400,
    ),
    type: DioExceptionType.badResponse,
  );
}
