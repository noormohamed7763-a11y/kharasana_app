import 'package:dio/dio.dart';

class ApiResponse<T> {
  final bool success;
  final String message;
  final T? data;
  final dynamic
      rawData; // الجسم الكامل للاستجابة للاستفادة من errorCode/isRetryable عند الفشل

  ApiResponse({
    required this.success,
    required this.message,
    this.data,
    this.rawData,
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
      rawData:
          json, // نحتفظ بالجسم الكامل (يتضمن errorCode, isRetryable عند الفشل)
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
///
/// ⚠️ محدث: يمرر كامل جسم الاستجابة الفاشلة (errorCode, message, isRetryable)
/// ليستفيد `mapDioError` منها بدلاً من إنشاء كائن جديد يفقد البيانات.
DioException apiFailure(
  ApiResponse<dynamic> response,
  String path,
) {
  // استخراج بيانات الخطأ من الـ ApiResponse (التي قد تحتوي errorCode, isRetryable)
  final dynamic rawData = response.rawData;

  Map<String, dynamic> errorData;
  if (rawData is Map<String, dynamic>) {
    // الخادم يعيد البيانات في حقل 'data' أو في الجذر
    errorData = Map<String, dynamic>.from(rawData);
    // نضمن وجود message للتوافقية
    if (!errorData.containsKey('message') && response.message.isNotEmpty) {
      errorData['message'] = response.message;
    }
  } else {
    errorData = {'message': response.message};
  }

  // نحاول استخراج statusCode من البيانات إن وجد، وإلا 400 كافتراضي
  final int statusCode = errorData['statusCode'] as int? ?? 400;

  return DioException(
    requestOptions: RequestOptions(path: path),
    response: Response(
      requestOptions: RequestOptions(path: path),
      data: errorData,
      statusCode: statusCode,
    ),
    type: DioExceptionType.badResponse,
  );
}
