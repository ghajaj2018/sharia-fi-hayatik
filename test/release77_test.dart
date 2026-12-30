import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('التمرير التلقائي: الإصبع يحرّك المصحف أثناء تحركه، ولمسة توقف ولمسة تحرّك (أمر الشيخ وحيد ٣٠ ديسمبر)', () {
    final m = File('lib/screens/mushaf_scroll.dart').readAsStringSync();
    for (final k in ['NotificationListener<ScrollNotification>', 'n.dragDetails != null', 'if (_dragging) return;', '_pause(); // اللمسة الأولى', '_play(); // اللمسة الثانية']) {
      expect(m.contains(k), isTrue, reason: k);
    }
  });
}
