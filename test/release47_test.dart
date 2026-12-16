import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// أمر المالك (١٦ ديسمبر ٩:٠٠–٩:٠٤ ص): «تحديث التطبيق» قسم رئيسي في الإعدادات كالصورة المعتمدة.
void main() {
  test('«تحديث التطبيق» قسم رئيسي في الإعدادات بفروعه', () {
    final s = File('lib/screens/settings.dart').readAsStringSync();
    expect(s.contains("_Branch(Icons.system_update_rounded, 0xFF2E7D32, s.ar ? 'تحديث التطبيق'"), isTrue);
    for (final t in ['البحث عن تحديث', 'تحميل أحدث نسخة', 'النسخة المثبّتة والإزالة']) {
      expect(s.contains(t), isTrue, reason: t);
    }
  });
}
