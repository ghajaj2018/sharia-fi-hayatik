import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('واجهة التجويد لوحة «سلسلة مصورات علم التجويد» ببطاقات تُلمس (أمر المالك ٢٧ ديسمبر ٦:٣٦ م)', () {
    final s = File('lib/screens/tajweed_boards.dart').readAsStringSync();
    expect(s.contains("Image.asset('assets/tajweed/00_1.jpg'"), isTrue);
    expect(s.contains('اضغط على أي بطاقة لتفتح لوحة بابها'), isTrue);
    expect(s.contains('[9, 10, 11, 12]'), isTrue);
    expect(File('assets/tajweed/00_1.jpg').existsSync(), isTrue);
  });
}
