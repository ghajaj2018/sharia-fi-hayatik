import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('لوحتا خلاصة الكتاب في صفحة التجويد المصوَّر (أمر المالك ٢٦ ديسمبر ٥:٠٥ م)', () {
    final s = File('lib/screens/tajweed_boards.dart').readAsStringSync();
    expect(s.contains("['00_1', '00_2']"), isTrue);
    expect(s.contains('خلاصة الكتاب مصوَّرة (لوحتان)'), isTrue);
    expect(File('assets/tajweed/00_1.jpg').existsSync(), isTrue);
    expect(File('assets/tajweed/00_2.jpg').existsSync(), isTrue);
  });
}
