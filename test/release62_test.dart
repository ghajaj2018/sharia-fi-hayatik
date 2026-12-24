import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٦٢: ملاحظات الشيخ وحيد على شاشة الشرح (اعتمدها المالك ٢٤ ديسمبر: «موافق 1 و2 و3»).
void main() {
  final s = File('lib/screens/bukhari_sharh.dart').readAsStringSync();
  test('١) عناصر الشرح مربعات ثلاثة في الصف، ظاهرة كلها', () {
    expect(s.contains('final w = (c.maxWidth - 16) / 3;'), isTrue);
    expect(s.contains('ListView(scrollDirection: Axis.horizontal'), isFalse);
  });
  test('٢) رسالة القلب بلون مميز، ٣) الكلمة في معاني الكلمات بالأزرق وأكبر', () {
    expect(s.contains("tab == 'رسالة للقلب' && k.isEmpty"), isTrue);
    expect(s.contains("tab == 'معاني الكلمات' && k.endsWith('r') ? size + 2"), isTrue);
    expect(s.contains('_wordBlue = Color(0xFF1565C0)'), isTrue);
  });
}
