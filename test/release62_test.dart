import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٦٢: من ملاحظات الشيخ وحيد على الشرح اعتمد المالك (٢٤ ديسمبر ٦:٢٨ ص) البند ٣ وحده:
/// الكلمة المشروحة في «معاني الكلمات» بالأزرق وبخط أكبر.
void main() {
  final s = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
  test('الكلمة في معاني الكلمات بالأزرق وأكبر، والتبويبات والألوان الأخرى كما كانت', () {
    expect(s.contains("tab == 'معاني الكلمات' && k.endsWith('r') ? size + 2"), isTrue);
    expect(s.contains('_wordBlue = Color(0xFF1565C0)'), isTrue);
    expect(s.contains('final w = (c.maxWidth - 16) / 3;'), isTrue); // ثلاثة فوق ثلاثة (أمر المالك ٨:٣٩ ص)
    expect(s.contains('ListView(scrollDirection: Axis.horizontal'), isFalse);
    expect(s.contains('_heartGreen'), isFalse);
  });

  test('البند ٤: نص الشرح أسود عريض وأكبر', () {
    expect(s.contains("k.contains('b') ? FontWeight.w800 : FontWeight.w700"), isTrue);
    expect(s.contains("? Colors.black"), isTrue);
    expect(s.contains("getDouble('bk_fs') ?? 19.0"), isTrue);
  });

  test('أمر ٢٤ ديسمبر ٨:٤٧ ص: أدوات المصحف تظهر وتختفي، والتقليب عمودي أو أفقي، والمسبحة ظاهرة دون سحب', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect(m.contains("'إخفاء الأدوات'"), isTrue);
    expect(m.contains("scrollDirection: _vertical(s) ? Axis.vertical : Axis.horizontal"), isTrue);
    expect(File('lib/screens/tasbih.dart').readAsStringSync().contains('Axis.horizontal'), isFalse);
  });
}
