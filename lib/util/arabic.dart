// توحيد النص العربي للبحث — نفس دالة ar_normalize في قاعدة البيانات.
final _diacritics = RegExp('[ؐ-ًؚ-ٰٟۖ-ۭـ]');
final _spaces = RegExp(r'\s+');

String normalizeArabic(String? input) {
  var s = (input ?? '').replaceAll(_diacritics, '');
  s = s
      .replaceAll(RegExp('[أإآٱ]'), 'ا')
      .replaceAll('ى', 'ي')
      .replaceAll('ة', 'ه')
      .replaceAll(RegExp('[ؤئ]'), 'ء');
  return s.replaceAll(_spaces, ' ').trim().toLowerCase();
}

const _arDigits = '٠١٢٣٤٥٦٧٨٩';

/// أرقام عربية مشرقية عند العربية.
String digits(Object n, bool ar) =>
    ar ? n.toString().replaceAllMapped(RegExp(r'\d'), (m) => _arDigits[int.parse(m[0]!)]) : n.toString();

/// يقبل الأرقام العربية والإنجليزية في حقول الإدخال.
double parseNumber(String s) {
  final latin = s.replaceAllMapped(RegExp('[٠-٩]'), (m) => _arDigits.indexOf(m[0]!).toString()).replaceAll(',', '').replaceAll('٬', '');
  final v = double.tryParse(latin.trim());
  return (v == null || v.isNaN || v < 0) ? 0 : v;
}
