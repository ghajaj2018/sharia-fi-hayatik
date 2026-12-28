import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/screens/tasbih.dart';

void main() {
  test('أوامر ٢٧–٢٨ ديسمبر: المسبحة صفحة كاملة بأدوات تظهر وتختفي وألوان الأخضر الثلاثة ولون الدائرة', () {
    final s = File('lib/screens/tasbih.dart').readAsStringSync();
    expect(tasbihThemes.length, 3);
    expect(tasbihThemes.map((t) => t.name), ['أخضر فاتح', 'أخضر', 'أخضر غامق']);
    expect(tasbihRingColors.length, 6);
    for (final w in ['الأذكار', 'تصفير', 'تراجع', 'العدد', 'إضافة', 'الأدوات', 'الألوان', 'لون الدائرة', 'لا تُطفأ', 'ملء الشاشة', 'اهتزاز', 'صوت']) {
      expect(s.contains("'$w'"), isTrue, reason: w);
    }
    // الضغط في أي مكان من الصفحة يَعُدّ، والدائرة بلا حبّات
    expect(s.contains("Key('tasbihTapArea')"), isTrue);
    expect(s.contains('HitTestBehavior.opaque, onTap: _tap'), isTrue);
    expect(s.contains('BeadPainter'), isFalse); // الدائرة بلا حبّات (و«bead» اليوم اسم صوت الحبّة)
    expect(s.contains('class _AdhkarList'), isTrue);
  });
}
