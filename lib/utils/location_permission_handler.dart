import 'package:permission_handler/permission_handler.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

/// كلاس مساعد لإدارة صلاحيات الموقع بشكل آمن ونظيف.
class LocationPermissionHandler {

  /// تطلب صلاحية الوصول للموقع وتُرجع 'true' إذا تم الحصول عليها، و 'false' خلاف ذلك.
  static Future<bool> requestLocationPermission(BuildContext context) async {
    // 1. التحقق من الحالة الحالية
    var status = await Permission.locationWhenInUse.status;

    if (status.isGranted) {
      return true;
    }

    // 2. إذا كانت الصلاحية مرفوضة للأبد، نطلب من المستخدم التوجه للإعدادات
    if (status.isPermanentlyDenied) {
      if (context.mounted) _showSettingsDialog(context);
      return false;
    }

    // 3. طلب الصلاحية إذا لم تكن ممنوحة
    status = await Permission.locationWhenInUse.request();

    if (status.isGranted) {
      if (defaultTargetPlatform != TargetPlatform.iOS) return true;

      var alwaysStatus = await Permission.locationAlways.status;
      if (!alwaysStatus.isGranted) {
        alwaysStatus = await Permission.locationAlways.request();
      }
      if (alwaysStatus.isGranted) return true;
      if (context.mounted) _showSettingsDialog(context);
      return false;
    } else if (status.isPermanentlyDenied) {
      if (context.mounted) _showSettingsDialog(context);
    }

    return false;
  }

  /// إظهار رسالة توضيحية تطلب من المستخدم تفعيل الصلاحية يدوياً من الإعدادات
  static void _showSettingsDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: const Text('صلاحية الموقع مطلوبة'),
        content: const Text(
          'نحتاج للوصول إلى موقعك لتفعيل ميزة التتبع اللحظي للطلبات. '
          'يرجى تفعيل صلاحية الموقع من إعدادات التطبيق.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('فتح الإعدادات'),
          ),
        ],
      ),
    );
  }
}
