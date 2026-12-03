sealed class Failure {
  final String messageAr;
  final bool isRetryable;
  final String? errorCode;

  const Failure(this.messageAr, {this.isRetryable = false, this.errorCode});
}

class NetworkFailure extends Failure {
  const NetworkFailure()
      : super('تعذر الاتصال بالخادم، تحقق من اتصال الإنترنت.',
            isRetryable: true, errorCode: 'NETWORK_ERROR');
}

class TimeoutFailure extends Failure {
  const TimeoutFailure()
      : super('استغرق الطلب وقتًا طويلاً.',
            isRetryable: true, errorCode: 'TIMEOUT');
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure()
      : super('انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً.',
            isRetryable: false, errorCode: 'UNAUTHORIZED');
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure()
      : super('لا تملك صلاحية تنفيذ هذا الإجراء.',
            isRetryable: false, errorCode: 'FORBIDDEN');
}

class ValidationFailure extends Failure {
  final Map<String, List<String>>? fieldErrors;
  const ValidationFailure(super.messageAr,
      {this.fieldErrors,
      super.isRetryable = false,
      super.errorCode = 'BAD_REQUEST'});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure()
      : super('البيانات المطلوبة غير موجودة.',
            isRetryable: false, errorCode: 'NOT_FOUND');
}

class ServerFailure extends Failure {
  const ServerFailure(
      {super.errorCode = 'SERVER_ERROR',
      bool isRetryable = true,
      String? message})
      : super(message ?? 'حدث خطأ في الخادم، يرجى المحاولة لاحقًا.',
            isRetryable: isRetryable);
}

class UnknownFailure extends Failure {
  const UnknownFailure()
      : super('حدث خطأ غير متوقع.',
            isRetryable: false, errorCode: 'UNKNOWN_ERROR');
}

class ParseFailure extends Failure {
  const ParseFailure(this.details)
      : super(
            'تعذر قراءة بيانات الخادم — تحقق من تطابق التطبيق مع الواجهة البرمجية.',
            isRetryable: false);

  final Object details;
}

String failureMessage(Object error) =>
    error is Failure ? error.messageAr : 'حدث خطأ غير متوقع.';
