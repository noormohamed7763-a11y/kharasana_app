import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

/// أداة موحدة لتطبيع أرقام الهواتف اليمنية وبناء روابط واتساب والاتصال والخرائط.
abstract final class YemeniContactHelper {
  /// يحوّل الأرقام العربية الهندية (٠-٩) إلى أرقام لاتينية (0-9).
  static String toLatinDigits(String input) {
    const arabicIndic = '٠١٢٣٤٥٦٧٨٩';
    const easternArabic = '۰۱۲۳۴۵۶۷۸۹';
    final buffer = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      final idx1 = arabicIndic.indexOf(ch);
      if (idx1 >= 0) {
        buffer.write(idx1);
        continue;
      }
      final idx2 = easternArabic.indexOf(ch);
      if (idx2 >= 0) {
        buffer.write(idx2);
        continue;
      }
      buffer.write(ch);
    }
    return buffer.toString();
  }

  /// يطبّع أي رقم هاتف يمني إلى الصيغة الدولية بدون `+` المناسبة لـ `wa.me`:
  /// - `777123456` -> `967777123456`
  /// - `0777123456` -> `967777123456`
  /// - `+967 0777 123 456` -> `967777123456`
  /// - `00967777123456` -> `967777123456`
  static String normalizeForWhatsApp(String rawPhone) {
    final digits = toLatinDigits(rawPhone).replaceAll(RegExp(r'\D'), '');
    if (digits.isEmpty) return '';

    var normalized = digits;
    if (normalized.startsWith('00')) {
      normalized = normalized.substring(2);
    }
    if (normalized.startsWith('9670') && normalized.length == 13) {
      return '967${normalized.substring(4)}';
    }
    if (normalized.startsWith('967') && normalized.length == 12) {
      return normalized;
    }
    if (normalized.startsWith('0') && normalized.length == 10) {
      return '967${normalized.substring(1)}';
    }
    if (normalized.length == 9 && normalized.startsWith('7')) {
      return '967$normalized';
    }
    return normalized;
  }

  /// يبني رابط واتساب رسمي مع رسالة ترحيب اختيارية.
  static Uri? buildWhatsAppUri(String rawPhone, {String? message}) {
    final number = normalizeForWhatsApp(rawPhone);
    if (number.isEmpty) return null;
    return Uri.https(
      'wa.me',
      '/$number',
      message != null && message.trim().isNotEmpty ? {'text': message} : null,
    );
  }

  /// يبني رابط اتصال هاتفي `tel:`.
  static Uri? buildTelUri(String rawPhone) {
    final cleaned = toLatinDigits(rawPhone).trim();
    if (cleaned.isEmpty) return null;
    return Uri(scheme: 'tel', path: cleaned);
  }

  /// يبني رابط خرائط جوجل لإحداثيات المصنع أو الموقع.
  static Uri buildGoogleMapsUri(double latitude, double longitude) {
    return Uri.https('www.google.com', '/maps/search/', {
      'api': '1',
      'query': '$latitude,$longitude',
    });
  }

  /// يفتح الرابط في التطبيق الخارجي المناسب (واتساب / الهاتف / الخرائط) مع تنبيه لطيف عند التعذّر.
  static Future<void> launchExternalUri(
    BuildContext context,
    Uri uri, {
    String errorMessage = 'تعذر فتح هذا الإجراء من هذا الجهاز.',
  }) async {
    var launched = false;
    try {
      launched = await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      launched = false;
    }
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(errorMessage)),
      );
    }
  }
}
