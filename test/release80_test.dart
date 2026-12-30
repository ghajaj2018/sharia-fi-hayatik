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
    expect(src.contains('initialValue: sel'), isTrue);
    expect(src.contains('Icons.bookmark'), isTrue);
    expect(src.contains('mushaf_last_surah'), isTrue);
  });
}
