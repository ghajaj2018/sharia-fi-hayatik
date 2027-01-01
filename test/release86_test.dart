import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('بلاغ المالك ١ يناير ٢٠٢٧ ١٠:٠٢ م: بعد التحديث تُعاد التنبيهات بقواعد الإصدار الجديد (رقم البناء في توقيع الترتيب)', () {
    final s = File('lib/logic/adhan.dart').readAsStringSync();
    expect(s.contains("final sig = jsonEncode([\"v2-native\", const String.fromEnvironment('APP_BUILD'"), isTrue);
  });
}
