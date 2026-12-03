/// تطبيع النص العربي لغرض البحث الذكي (أ/إ/آ ← ا، ة ← ه، ى ← ي، إزالة التشكيل).
String normalizeArabic(String input) {
  final stripped = input.replaceAll(RegExp(r'[\u064B-\u065F\u0670\u0640]'), '');
  return stripped
      .replaceAll('أ', 'ا')
      .replaceAll('إ', 'ا')
      .replaceAll('آ', 'ا')
      .replaceAll('ة', 'ه')
      .replaceAll('ى', 'ي')
      .toLowerCase()
      .trim();
}

bool arabicContains(String? source, String query) {
  if (query.trim().isEmpty) return true;
  if (source == null || source.isEmpty) return false;
  return normalizeArabic(source).contains(normalizeArabic(query));
}
