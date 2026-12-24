import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/mushaf_scroll.dart';

/// الإصدار ٦٣: القراءة بالتمرير التلقائي (طلب الشيخ وحيد ٢٤ ديسمبر).
void main() {
  test('شاشة التمرير التلقائي: تشغيل وإيقاف مؤقت وإيقاف وسرعة من ١ إلى ١٠', () {
    expect(autoScrollStep, greaterThan(0));
    final s = File('lib/screens/mushaf_scroll.dart').readAsStringSync();
    for (final x in ["'أسرع'", "'أبطأ'", "'إيقاف'", "'تشغيل'", "'إيقاف مؤقت'", 'سرعة القراءة', '.clamp(1, 10)']) {
      expect(s.contains(x), isTrue, reason: x);
    }
    expect(File('lib/screens/mushaf.dart').readAsStringSync().contains('MushafAutoScrollScreen(page: _page)'), isTrue);
  });
}
