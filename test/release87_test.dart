import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ١ يناير ٢٠٢٧ ١٠:٣٤ م: حذف الملاحظات الظاهرة (١–٦)', () {
    String f(String p) => File(p).readAsStringSync();
    expect(f('lib/widgets.dart').contains("=> true\n      ? const SizedBox.shrink()"), isTrue, reason: 'محتوى تجريبي للعرض');
    expect(f('lib/screens/sunnah.dart').contains("Text('شرح الحديث وتطبيقه العملي يُضافان"), isFalse);
    expect(f('lib/screens/sunnah.dart').contains("Text(s.t('noH')"), isFalse);
    expect(f('lib/screens/turath_search.dart').contains('r.error == TurathSearch.closed'), isTrue);
    expect(f('lib/screens/adhan_adhkar.dart').contains('متاحان في تطبيق الهاتف'), isFalse);
    expect(f('lib/screens/downloads.dart').contains("Text('التحميل متاح في تطبيق الهاتف.')"), isFalse);
  });
}
