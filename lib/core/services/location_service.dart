import 'dart:async';
import 'package:geolocator/geolocator.dart';

/// سبب فشل التقاط الموقع — يُستخدم لعرض رسالة مناسبة للمستخدم
/// بدل رسالة عامة واحدة لا تميّز بين «الموقع مُغلق» و«الإذن مرفوض».
enum LocationFailureReason {
  /// خدمة الموقع (GPS) مُطفأة في إعدادات الجهاز.
  serviceDisabled,

  /// المستخدم رفض إذن الوصول للموقع.
  permissionDenied,

  /// المستخدم رفض إذن الوصول للموقع «نهائياً» — لا يُطلب مرة أخرى.
  permissionDeniedForever,

  /// تعذّر التقاط الإحداثيات (داخل مبنى، إشارة ضعيفة، إلخ).
  positionUnavailable,

  /// خطأ غير متوقع.
  unknown,
}

class LocationCaptureException implements Exception {
  const LocationCaptureException(this.reason, [this.details]);

  final LocationFailureReason reason;
  final String? details;

  /// رسالة عربية موجّهة للمستخدم — تشرح ما عليه فعله، لا ما حدث تقنياً.
  String get messageAr => switch (reason) {
        LocationFailureReason.serviceDisabled =>
          'خدمة تحديد الموقع مُغلقة. فعّل GPS من إعدادات الجهاز ثم أعد المحاولة.',
        LocationFailureReason.permissionDenied =>
          'يحتاج التطبيق إذن الوصول للموقع لتحديد موقع صبّ الخرسانة.',
        LocationFailureReason.permissionDeniedForever =>
          'إذن الوصول للموقع مرفوض. فعّله من إعدادات الجهاز ثم أعد المحاولة.',
        LocationFailureReason.positionUnavailable =>
          'تعذّر تحديد موقعك الآن. انتقل إلى مكان مكشوف أو أدخل وصف الموقع يدوياً.',
        LocationFailureReason.unknown =>
          'تعذّر تحديد الموقع. حاول مجدداً أو أدخل وصف الموقع يدوياً.',
      };

  @override
  String toString() =>
      'LocationCaptureException(${reason.name}${details == null ? '' : ': $details'})';
}

/// خدمة التقاط الموقع الجغرافي.
///
/// الغرض: تثبيت موقع صبّ الخرسانة لحظة إنشاء الطلب، فتصبح كلمة
/// «بجانب الجامع» غير لازمة — فالمصنع والسائق يعرفان نقطة الصبّ بدقة.
class LocationService {
  const LocationService();

  /// يطلب الإذن إن لزم، ثم يقرأ الإحداثيات بدقة عالية.
  ///
  /// يرمي [LocationCaptureException] في كل حالات الفشل — لا تُرمى
  /// استثناءات نصية، لأن الواجهة تعرض `message` ولا يعرف سببها.
  Future<Position> getCurrentPosition({
    Duration timeout = const Duration(seconds: 20),
  }) async {
    try {
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        throw const LocationCaptureException(
          LocationFailureReason.serviceDisabled,
        );
      }

      var permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          throw const LocationCaptureException(
            LocationFailureReason.permissionDenied,
          );
        }
      }

      if (permission == LocationPermission.deniedForever) {
        throw const LocationCaptureException(
          LocationFailureReason.permissionDeniedForever,
        );
      }

      return await Geolocator.getCurrentPosition(
        locationSettings: LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: timeout,
        ),
      ).timeout(timeout);
    } on LocationCaptureException {
      rethrow;
    } on TimeoutException {
      throw const LocationCaptureException(
        LocationFailureReason.positionUnavailable,
        'انتهت مهلة قراءة الموقع',
      );
    } on LocationServiceDisabledException {
      throw const LocationCaptureException(
        LocationFailureReason.serviceDisabled,
      );
    } on PermissionDeniedException {
      throw const LocationCaptureException(
        LocationFailureReason.permissionDenied,
      );
    } catch (e) {
      throw LocationCaptureException(
        LocationFailureReason.unknown,
        e.toString(),
      );
    }
  }
}
