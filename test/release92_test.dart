import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ١١:٠٨ ص: الساعة الآن في مربع المواقيت، تتحدّث كل ثانية', () {
    final s = File('lib/screens/home.dart').readAsStringSync();
    expect(s.contains("key: const Key('homeClock')"), isTrue);
    expect(s.contains('Timer.periodic(const Duration(seconds: 1)'), isTrue);
  });
}
