import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/tasbih.dart';

void main() {
  test('نص الذكر كاملاً يصغر وحده ويُكبَّر ويُصغَّر (أمر المالك ٣٠ ديسمبر)', () {
    final m = File('lib/screens/tasbih.dart').readAsStringSync();
    expect(m.contains("Key('tasbihFullText')"), isTrue);
    expect(m.contains('BoxFit.scaleDown'), isTrue);
    expect(m.contains('maxLines: 4,\n                          overflow: TextOverflow.ellipsis'), isFalse);
    expect(tasbihTextSize(20), greaterThan(tasbihTextSize(500)));
  });
}
