import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('أمر المالك ٢ يناير ٢٠٢٧ ٧:٥٤ ص: صورة الشيخ على قناة الفتاوى', () {
    expect(File('assets/channels/fatawa.jpg').existsSync(), isTrue);
    final s = File('lib/screens/waheed_channels.dart').readAsStringSync();
    expect(s.contains("'https://www.youtube.com/@fatawabaly': 'assets/channels/fatawa.jpg'"), isTrue);
    expect(File('pubspec.yaml').readAsStringSync().contains('- assets/channels/'), isTrue);
  });
}
