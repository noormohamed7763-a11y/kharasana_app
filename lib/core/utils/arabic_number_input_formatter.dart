import 'package:flutter/services.dart';

class ArabicNumberInputFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.text.isEmpty) return newValue;

    String text = newValue.text;

    // 1. تحويل الأرقام الهندية (٠-٩) والبديلة (۰-۹) إلى لاتينية (0-9)
    const Map<String, String> arabicMap = {
      '٠': '0',
      '١': '1',
      '٢': '2',
      '٣': '3',
      '٤': '4',
      '٥': '5',
      '٦': '6',
      '٧': '7',
      '٨': '8',
      '٩': '9',
      '۰': '0',
      '۱': '1',
      '۲': '2',
      '۳': '3',
      '۴': '4',
      '۵': '5',
      '۶': '6',
      '۷': '7',
      '۸': '8',
      '۹': '9',
    };

    // 2. تحويل الفواصل العربية (، ٫) إلى نقطة عشرية (.)
    text = text.replaceAll('،', '.').replaceAll('٫', '.');

    // تطبيق الاستبدال
    String newText = '';
    for (int i = 0; i < text.length; i++) {
      newText += arabicMap[text[i]] ?? text[i];
    }

    return TextEditingValue(
      text: newText,
      selection: newValue.selection,
    );
  }
}
