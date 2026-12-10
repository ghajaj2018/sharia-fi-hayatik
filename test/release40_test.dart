import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٤٠ — أوامر المالك بعد تجربة الإصدار ٣٩.
void main() {
  test('تذييل «حول البرنامج» في أسفل الواجهة الرئيسية، وهو نفسه في الصفحات الداخلية', () {
    final home = File('lib/screens/home.dart').readAsStringSync();
    final w = File('lib/widgets.dart').readAsStringSync();
    expect(home.contains('const CreditFooter(),'), isTrue);
    expect(w.contains('class CreditFooter'), isTrue);
    expect("const CreditFooter(),".allMatches(w).length, 1); // AppPage يستعمل التذييل نفسه
    final l = File('lib/l10n.dart').readAsStringSync();
    for (final x in ['وافهم، واعمل', 'وقفٌ لله تعالى وصدقة جارية', 'حول البرنامج', 'تحت إشراف الشيخ وحيد بالي', 'تصميم المبرمج جمال حجاج', '© جميع الحقوق محفوظة']) {
      expect(l.contains(x), isTrue, reason: x);
    }
  });
}
