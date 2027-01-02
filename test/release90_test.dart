import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ٦:٤٨ ص: لا عبارات إذن ومراجعة وملاحظات داخلية في التطبيق', () {
    String f(String p) => File(p).readAsStringSync();
    expect(f('lib/screens/hadith_finder.dart').contains("'شرح مكتوب على طريقة موسوعة الشرح الإيماني"), isFalse);
    expect(f('lib/screens/extra_texts.dart').contains('مضمّن، اضغط'), isFalse);
    expect(f('lib/screens/six_books.dart').contains("'النص من مصدر رقمي مفتوح"), isFalse);
    expect(f('lib/logic/turath.dart').contains('تحديث خادم البحث الذكي'), isFalse);
    expect(f('lib/screens/adhan_adhkar.dart').contains("'بدل الناطق الآلي"), isFalse);
    // «احذف كل الملاحظات وابقي تصميم وبرمجة المبرمج جمال حجاج»
    expect(f('lib/screens/quran.dart').contains("Text(s.t('pending')"), isFalse);
    // أمر المالك (٧:٠١ ص): سطر المبرمج في الصفحة الأولى وحدها كما هو
    // ثم (٧:٠٦ ص): «وفي الاعدادات ليس فيها مشكلة» — يبقى في حول البرنامج بالإعدادات أيضاً
    expect(f('lib/l10n.dart').contains('تصميم وبرمجة: المبرمج جمال حجاج'), isTrue);
    expect(f('lib/widgets.dart').contains("'تصميم وبرمجة: '"), isTrue);
    expect(f('lib/screens/settings.dart').contains("Text(s.t('review'))"), isTrue, reason: 'تبقى: كل شرح وحكم يمر بمراجعة اللجنة العلمية (أمر المالك ٦:٥٧ ص)');
  });
}
