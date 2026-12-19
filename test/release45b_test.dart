import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// أمر المالك (١٥ ديسمبر ٦:٢٩ م): «حول البرنامج» بالشكل المعتمد أسفل الصفحات، بمسافات صغيرة.
void main() {
  test('تذييل «حول البرنامج» بالأسطر الخمسة والمسافات الصغيرة', () {
    final w = File('lib/widgets.dart').readAsStringSync();
    for (final x in ['حول البرنامج', 'تطبيق الشريعة في حياتك', ' — تعلَّم، وافهم، واعمل', 'الإشراف العلمي: ', 'فضيلة الشيخ وحيد عبد السلام بالي',
        'المادة العلمية: ', 'مجموعة من الباحثين', 'تصميم وبرمجة: ', 'المبرمج جمال حجاج', 'وقفٌ لله تعالى وصدقة جارية — © جميع الحقوق محفوظة']) {
      expect(w.contains(x), isTrue, reason: x);
    }
    expect(w.contains('height: 1.35'), isTrue);
  });

  test('«حول البرنامج» أسفل الرئيسية وحدها (أمر المالك ١٩ ديسمبر ٢:٠٧ م)', () {
    for (final f in ['extra_texts', 'quran_menu', 'bookmarks', 'settings', 'tafsir_search', 'memorize', 'turath_search', 'tools']) {
      expect(File('lib/screens/$f.dart').readAsStringSync().contains('CreditFooter()'), isFalse, reason: f);
    }
    expect(File('lib/screens/home.dart').readAsStringSync().contains('CreditFooter()'), isTrue);
  });
}
