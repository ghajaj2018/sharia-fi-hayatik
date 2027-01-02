import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ٦:٤٧ ص: لا عبارة «بإذن فضيلة الشيخ وطلبه» في صوتيات الشيخ', () {
    final s = File('lib/screens/waheed_audio.dart').readAsStringSync();
    expect(s.contains("subtitle: 'بإذن فضيلة الشيخ وطلبه'"), isFalse);
  });
}
