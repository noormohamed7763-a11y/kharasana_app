import 'package:url_launcher/url_launcher.dart';

/// بناء روابط فتح الموقع في تطبيق الخرائط.
///
/// لماذا [MapLink] بدل رابط جاهز: تطبيق الخ��ائط في اليمن غير موحّد
/// (Google Maps، أو خرائط محلية، أو المتصفح)، فيُفتح الرابط أولاً في
/// المتصفح/تطبيق الخرائط الافتراضي،时可以 للمستخدم الاختيار. الرابط
/// содержит الإحداثيات لا العنوان النصي، لأن النص العربي يُرمَّز بشكل
/// مختلف بين التطبيقات وقد يُفقد.
class MapLink {
  const MapLink._();

  /// رابط `geo:` — يفتح تطبيق الخرائط مباشرة على الإحداثيات.
  ///
  /// بعض الأجهزة (。特に那些 بلا Google Play Services) لا تتعامل مع
  /// مخطط `geo:`، لذا يُستخدم المتصفح كرابط احتياطي.
  static Uri geoUri(double latitude, double longitude, {String? label}) {
    final query = label == null || label.trim().isEmpty
        ? '$latitude,$longitude'
        : '$latitude,$longitude?q=$latitude,$longitude(${Uri.encodeComponent(label)})';
    return Uri.parse('geo:$query');
  }

  /// رابط يعمل على أي جهاز: يفتح صفحة خرائط في المتصفح.
  static Uri browserUri(double latitude, double longitude, {String? label}) {
    final params = {
      'api': '1',
      'query': label == null || label.trim().isEmpty
          ? '$latitude,$longitude'
          : '$latitude,$longitude (${label.trim()})',
    };
    return Uri.https('www.google.com', '/maps/search/', params);
  }

  /// يفتح الموقع في تطبيق الخرائط، ويعود للمتصفح إن لم يقبل الجهاز
  /// مخطط `geo:`.
  ///
  /// يُرجع `false` إن فشل الفتح بالعائلين — يستدعيهCaller لعرض رسالة.
  static Future<bool> open(
    double latitude,
    double longitude, {
    String? label,
  }) async {
    final geo = geoUri(latitude, longitude, label: label);
    if (await _tryLaunch(geo)) return true;

    final browser = browserUri(latitude, longitude, label: label);
    return _tryLaunch(browser);
  }

  static Future<bool> _tryLaunch(Uri uri) async {
    try {
      if (await canLaunchUrl(uri)) {
        return await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } catch (_) {
      // بعض الأجهزة تُرجع استثناءً على `canLaunchUrl` بدل `false`.
      return false;
    }
    return false;
  }
}
