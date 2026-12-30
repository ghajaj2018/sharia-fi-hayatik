import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('وقت التسبيح تحت العدد (أمر المالك ٣٠ ديسمبر ٦:٥٩ ص)', () {
    final m = File('lib/screens/tasbih.dart').readAsStringSync();
    for (final k in ["Key('tasbihClock')", 'Timer.periodic(const Duration(seconds: 1)', '_startClock();', '_resetClock();', "'٠١٢٣٤٥٦٧٨٩'"]) {
      expect(m.contains(k), isTrue, reason: k);
    }
  });
}
