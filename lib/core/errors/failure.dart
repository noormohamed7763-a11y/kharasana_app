sealed class Failure {
  final String messageAr;
  final bool isRetryable;
  const Failure(this.messageAr, {this.isRetryable = false});
}

class NetworkFailure extends Failure {
  const NetworkFailure()
      : super('تعذر الاتصال بالخادم، تحقق من اتصال الإنترنت.', isRetryable: true);
}

class TimeoutFailure extends Failure {
  const TimeoutFailure() : super('استغرق الطلب وقتًا طويلاً.', isRetryable: true);
}

class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure()
      : super('انتهت صلاحية الجلسة، يرجى تسجيل الدخول مجدداً.', isRetryable: false);
}

class ForbiddenFailure extends Failure {
  const ForbiddenFailure() : super('لا تملك صلاحية تنفيذ هذا الإجراء.', isRetryable: false);
}

class ValidationFailure extends Failure {
  final Map<String, List<String>>? fieldErrors;
  const ValidationFailure(super.messageAr, {this.fieldErrors, super.isRetryable = false});
}

class NotFoundFailure extends Failure {
  const NotFoundFailure() : super('البيانات المطلوبة غير موجودة.', isRetryable: false);
}

class ServerFailure extends Failure {
  const ServerFailure() : super('حدث خطأ في الخادم، يرجى المحاولة لاحقًا.', isRetryable: true);
}

class UnknownFailure extends Failure {
  const UnknownFailure() : super('حدث خطأ غير متوقع.', isRetryable: false);
}

class ParseFailure extends Failure {
  const ParseFailure(this.details)
      : super('تعذر قراءة بيانات الخادم — تحقق من تطابق التطبيق مع الواجهة البرمجية.', isRetryable: false);

  final Object details;
}

String failureMessage(Object error) =>
    error is Failure ? error.messageAr : 'حدث خطأ غير متوقع.';
