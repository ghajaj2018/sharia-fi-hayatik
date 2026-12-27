import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/recitation.dart';

/// الإصدار ٦١: سرعة التلاوة لكل القرّاء (أمر المالك ٢٣ ديسمبر ٢٠٢٦).
void main() {
  test('السرعات من ٠٫٥ إلى ٢ وفيها العادية', () {
    expect(Recitation.speeds, [0.5, 0.75, 1.0, 1.25, 1.5, 2.0]);
    expect(speedLabel(1.0, true), '١×');
    expect(speedLabel(0.5, true), '٠٫٥×');
    expect(speedLabel(1.25, true), '١٫٢٥×');
    expect(speedLabel(2.0, false), '2×');
  });

  test('زر السرعة في المصحف وشاشة السورة والتحفيظ', () {
    for (final f in ['mushaf', 'quran', 'memorize']) {
      expect(File('lib/screens/$f.dart').readAsStringSync().contains('SpeedButton('), isTrue, reason: f);
    }
  });

  test('المصحف أفقياً: الصفحة بعرض الشاشة مع التمرير (أمر المالك ٢٣ ديسمبر)', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(m.contains('Orientation.landscape'), isTrue);
    // بعد أمر المالك (٢٧ ديسمبر ٨:٥٤ م): الصفحات في الوضع الأفقي قائمة واحدة بعرض الشاشة تُسحب يدوياً
    expect(m.contains("Key('mushafLandList')"), isTrue);
    expect(m.contains('_ph(i + 1, k.maxWidth)'), isTrue);
    expect(RegExp(r'_zoom\(bx0?, ').allMatches(m).length, 4);
  });

  test('الخط الغامق يتبع اختيار المستخدم في الوضعين (أمر المالك ٢٧ ديسمبر ٨:٥٤ م: «تفتيحه غير مفعل»)', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect('bold: s.mushafBold || _land'.allMatches(m).length, 0);
    expect('bold: s.mushafBold,'.allMatches(m).length, 2);
  });
}
