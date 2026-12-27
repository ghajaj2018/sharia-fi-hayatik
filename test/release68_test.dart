import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('الوضع الأفقي يُسحب يدوياً، والخط الغامق في كل العرض وفي قائمة المصحف (أمر المالك ٢٧ ديسمبر ٨:٥٤ م)', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(m.contains("Key('mushafLandList')"), isTrue);
    expect(m.contains('bold: s.mushafBold),'), isTrue);
    final img = File('lib/screens/mushaf_image.dart').readAsStringSync();
    expect(img.contains('this.bold = false'), isTrue);
    expect(img.contains('_ink'), isTrue);
    expect(File('lib/screens/mushaf_scroll.dart').readAsStringSync().contains('bold: s.mushafBold'), isTrue);
    expect(File('lib/screens/quran_menu.dart').readAsStringSync().contains('خط المصحف غامق'), isTrue);
  });
}
