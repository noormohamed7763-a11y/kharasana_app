import 'api_enums.dart';

/// وحدة القواعد الهندسية والقاموس الميداني لسوق الخرسانة الجاهزة في صنعاء.
/// مفصولة ومستقلة تماماً عن واجهات العرض لسهولة الصيانة والاختبار.
abstract final class SanaaConcreteGuide {
  static const double pumpLumpSumThresholdM3 = 25.0;
  static const double standardMixerCapacityM3 = 9.0;
  static const double hordiCubicMetersPerSqm = 0.20;

  /// يعيد الوصف الميداني المفهوم في سوق صنعاء لرتبة المقاومة (عيار المكعب + عدد الأكياس).
  static String popularGradeDescription(int strength) {
    if (strength <= 0) return '';
    if (strength <= 160) return 'عيار 150 · 4 أكياس (نظافة)';
    if (strength <= 220) return 'عيار 200 · 5 أكياس (أرضيات)';
    if (strength <= 275) return 'عيار 250 · 6 أكياس (أسقف ومسلح)';
    if (strength <= 325) return 'عيار 300 · 7 أكياس (أعمدة وخزانات)';
    if (strength <= 375) return 'عيار 350 · 8 أكياس (أبراج وفلات)';
    return 'عيار $strength · 9 أكياس (منشآت خاصة)';
  }

  /// يدمج اسم الصنف مع وصفه الصنعاني لسهولة الفهم من المواطن والمقاول والمهندس.
  static String formatConcreteDisplayName(String name, int strength) {
    final hint = popularGradeDescription(strength);
    if (hint.isEmpty || name.contains('أكياس')) {
      return '$name · قوة $strength';
    }
    return '$name · $hint';
  }

  /// هل الخلطة تتضمن مواصفات مخصصة ترفع التكلفة أو تتطلب مراجعة تسعير من المصنع؟
  static bool isCustomMix({
    required CementType cement,
    required AggregateSize aggregate,
    required Admixture admixture,
  }) {
    return cement == CementType.sulphateResistant ||
        aggregate == AggregateSize.size12mm ||
        admixture == Admixture.waterproof ||
        admixture == Admixture.winterAccelerator ||
        admixture == Admixture.retarder;
  }

  /// يعيد قائمة موجزة بالمواصفات الخاصة غير القياسية المختارة في الطلب.
  static List<String> customMixHighlights({
    required CementType cement,
    required AggregateSize aggregate,
    required Admixture admixture,
  }) {
    final items = <String>[];
    if (cement == CementType.sulphateResistant) {
      items.add('إسمنت مقاوم للأملاح (SRC)');
    }
    if (aggregate == AggregateSize.size12mm) {
      items.add('كري صغير 12 ملم');
    }
    switch (admixture) {
      case Admixture.waterproof:
        items.add('عازل مائي للخزانات');
      case Admixture.winterAccelerator:
        items.add('مسرّع شك شتوي');
      case Admixture.retarder:
        items.add('مؤخر شك للمسافات');
      case Admixture.none:
      case Admixture.plasticizer:
        break;
    }
    return items;
  }

  /// هل الكمية مع طلب المضخة تقع دون الحد الأدنى فتستوجب تنبيه «مقطوعية فتحة البمب»؟
  static bool requiresPumpLumpSumNotice({
    required bool needPump,
    required double? quantity,
  }) {
    return needPump &&
        quantity != null &&
        quantity > 0 &&
        quantity < pumpLumpSumThresholdM3;
  }

  /// يحسب عدد رحلات الخلاطات المتوقعة عند النقل عبر أسطول المصنع.
  static int estimateMixerTrips({
    required double? quantity,
    required TransportMethod transportMethod,
  }) {
    if (transportMethod != TransportMethod.factoryTransport ||
        quantity == null ||
        quantity <= 0) {
      return 0;
    }
    return (quantity / standardMixerCapacityM3).ceil();
  }

  /// يحسب الحجم التقديري للسقف الهوردي من المساحة بالمتر المربع.
  static double calculateHordiVolume(
    double areaSqm, {
    bool includeWaste5Percent = true,
  }) {
    if (areaSqm <= 0) return 0;
    final baseVol = areaSqm * hordiCubicMetersPerSqm;
    final withWaste = includeWaste5Percent ? baseVol * 1.05 : baseVol;
    return (withWaste * 10).round() / 10.0;
  }
}
