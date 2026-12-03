import 'package:flutter_test/flutter_test.dart';
import 'package:kharasana_app/core/utils/api_enums.dart';
import 'package:kharasana_app/core/utils/sanaa_concrete_guide.dart';

void main() {
  group('SanaaConcreteGuide', () {
    test('formats popular Sanaa concrete grade descriptions', () {
      expect(
        SanaaConcreteGuide.popularGradeDescription(150),
        contains('4 أكياس'),
      );
      expect(
        SanaaConcreteGuide.popularGradeDescription(250),
        contains('6 أكياس'),
      );
      expect(
        SanaaConcreteGuide.popularGradeDescription(300),
        contains('7 أكياس'),
      );
    });

    test('detects custom concrete mixes requiring pricing review', () {
      expect(
        SanaaConcreteGuide.isCustomMix(
          cement: CementType.ordinary,
          aggregate: AggregateSize.size20mm,
          admixture: Admixture.plasticizer,
        ),
        isFalse,
      );
      expect(
        SanaaConcreteGuide.isCustomMix(
          cement: CementType.sulphateResistant,
          aggregate: AggregateSize.size20mm,
          admixture: Admixture.waterproof,
        ),
        isTrue,
      );
    });

    test('triggers pump lump sum notice for pours below 25 m3', () {
      expect(
        SanaaConcreteGuide.requiresPumpLumpSumNotice(
          needPump: true,
          quantity: 18,
        ),
        isTrue,
      );
      expect(
        SanaaConcreteGuide.requiresPumpLumpSumNotice(
          needPump: true,
          quantity: 30,
        ),
        isFalse,
      );
    });

    test('calculates Hordi slab volume with 5% waste factor', () {
      expect(SanaaConcreteGuide.calculateHordiVolume(200), 42.0);
    });
  });
}
