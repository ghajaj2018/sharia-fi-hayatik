import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/bukhari_sharh.dart';

/// الإصدار ٥٣ — تقرير الشيخ وحيد (١٩ ديسمبر): المرحلتان الأولى والثانية.
void main() {
  test('معاينة الفهرس تُقطع عند نهاية كلمة', () {
    expect(wordCut('فَقَالَ: يَا رَسُولَ الل'), 'فَقَالَ: يَا رَسُولَ');
    expect(wordCut('كلمة'), 'كلمة');
    expect(wordCut('إنما الأعمال بالنيات'), 'إنما الأعمال');
  });

  test('شاشة الحديث: تبويبات وقوائم منسدلة والتشكيل والخط والحفظ والنسخ المرن ودرجة الحديث', () {
    final s = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
    for (final x in [
      "'إظهار التشكيل'", "'تكبير الخط'", "'الخط والتشكيل'", "'حفظ'", "'نسخ متن الحديث فقط'", "'نسخ المادة كاملة بالتشكيل'",
      "'نسخ المادة كاملة بدون تشكيل'", "'رسالة للقلب'", "'معاني الكلمات'", "'المعنى الإجمالي'", "'الأحكام'", "'التطبيق العملي'",
      'درجة الحديث', "'مقروء'", 'secs[i].tab,', 'Scrollable.ensureVisible',
    ]) {
      expect(s.contains(x), isTrue, reason: x);
    }
    final search = File('lib/screens/search.dart').readAsStringSync();
    expect(search.contains("case 'bk':"), isTrue); // الحديث المحفوظ يُفتح من «المفضلة»
  });

  test('«حول البرنامج» أسفل الرئيسية وحدها، وشريط ثابت خلف شريط الحالة', () {
    expect(File('lib/widgets.dart').readAsStringSync().contains('statusStripColor'), isTrue);
    expect(File('lib/main.dart').readAsStringSync().contains('valueListenable: statusStripColor'), isTrue);
    expect(File('lib/screens/home.dart').readAsStringSync().contains('CreditFooter'), isTrue);
    expect(File('lib/screens/tools.dart').readAsStringSync().contains('CreditFooter'), isFalse);
  });
}
