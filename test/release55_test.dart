import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// أمر المالك (٢٠ ديسمبر): شريط الحالة شفاف لتظهر الساعة والنت والبطارية
void main() {
  test('شريط الحالة شفاف ورموزه بيضاء', () {
    final m = File('lib/main.dart').readAsStringSync();
    expect(m.contains('statusBarColor: Colors.transparent'), isTrue);
    expect(m.contains('statusBarIconBrightness: Brightness.light'), isTrue);
    expect(File('lib/widgets.dart').readAsStringSync().contains('ValueNotifier<Color>(const Color(0x00000000))'), isTrue);
    expect(File('lib/screens/mushaf.dart').readAsStringSync().contains('statusStripColor.value = MushafColors.blueDeep'), isTrue);
  });
}
