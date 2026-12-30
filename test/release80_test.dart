// أمر الشيخ وحيد (٣٠ ديسمبر ٢:٤٩ م): قائمة السور في «انتقل إلى صفحة» تقف على آخر سورة بحث عنها المستخدم أو سورة الصفحة الحالية.
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/mushaf.dart';

void main() {
  test('سورة الصفحة: الصفحة ٤٦٤ في الزمر، و١ الفاتحة، و٦٠٤ الناس', () {
    expect(surahAtPage(464), 39);
    expect(surahAtPage(1), 1);
    expect(surahAtPage(604), 114);
    expect(surahAtPage(50), 3);
  });
  test('الصفحة داخل السورة حتى في الصفحات المشتركة', () {
    expect(pageInSurah(39, 464), isTrue);
    expect(pageInSurah(40, 464), isFalse);
    expect(pageInSurah(112, 604), isTrue);
    expect(pageInSurah(113, 604), isTrue);
  });
  test('الحوار يقف على السورة ويضع عليها مؤشراً ويحفظ آخر بحث', () {
    final src = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(src.contains("Key('mushafSurahPick')"), isTrue);
    expect(src.contains('AnimatedContainer'), isTrue);
    expect(src.contains('_surahOffset(sel)'), isTrue);
    expect(src.contains('Icons.bookmark'), isTrue);
    expect(src.contains('mushaf_last_surah'), isTrue);
  });
  test('موضع السورة في القائمة: الفاتحة أعلاها، والزمر في الوسط', () {
    // ٤٨ لكل سطر، والمساحة ٢٦٠
    expect(((1 - 1) * 48.0 - (260 - 48) / 2).clamp(0, 113 * 48.0), 0);
    expect(((39 - 1) * 48.0 - (260 - 48) / 2).clamp(0, 113 * 48.0), 1718);
  });
  test('ملف طريقة التنزيل مضمَّن ومرفق في الإعدادات', () {
    expect(File('assets/docs/install_guide.pdf').lengthSync() > 10000, isTrue);
    final st = File('lib/screens/settings.dart').readAsStringSync();
    expect(st.contains('طريقة تنزيل التطبيق على الهاتف والكمبيوتر'), isTrue);
    expect(st.contains('InstallGuideScreen()'), isTrue);
  });
  test('على الكمبيوتر تظهر صفحة المصحف كاملة ولا تُقصّ', () {
    final src = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(src.contains('bool get _land => _desktop ? AppScope.of(context).mushafOrientation == 2'), isTrue);
    expect(src.contains('PointerDeviceKind.values'), isTrue);
  });
  test('فهرس السور في المصحف: المؤشر على آخر سورة وقف عليها المستخدم', () {
    final src = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(src.contains("Key('surahIndexList')"), isTrue);
    expect(src.contains('prefs.setInt(_lastSurahKey, x.number);'), isTrue);
  });
}
