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

/// الأرقام العربية (٠–٩) والفارسية إلى 0–9 لقراءتها عدداً.
String toLatinDigits(String s) => s.replaceAllMapped(RegExp('[٠-٩۰-۹]'), (m) {
      final c = m.group(0)!.codeUnitAt(0);
      return String.fromCharCode(0x30 + (c >= 0x06F0 ? c - 0x06F0 : c - 0x0660));
    });

/// مفتاح بحث يطابق جزءاً من آية بالرسم العثماني مع ما يكتبه المستخدم بالإملاء المعتاد:
/// «الصلوٰة» = «الصلاة»، «يٰٓأيها» = «يا أيها»، «إبرٰهـۧم» = «إبراهيم»، «ءامنوا» = «آمنوا».
/// يوحّد النص ثم يحذف الألف والهمزة والمسافات، لأنها أكثر ما يختلف فيه الرسمان.
String quranKey(String? input) {
  var s = (input ?? '').replaceAll(RegExp('و[ً-ٟ]*ٰ'), 'ا').replaceAll(RegExp('[ۦۧ]'), 'ي');
  return normalizeArabic(s).replaceAll(RegExp('[اء ]'), '');
}
