import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/logic/mushaf_tint.dart';

/// الإصدار ٣٢ — أمر المالك (٩ ديسمبر): «لوّن مصحفك» بألوان صورته الستة، و«التحكم بالإشعارات».
void main() {
  test('تسعة ألوان (أمر المالك ١:٥٠ م) أولها أزرق مصحف المدينة الأصلي، والورق فاتح والإطار غامق', () {
    expect(mushafTints.length, 9);
    expect(mushafTints.first.dark, isNull);
    expect(tintFilter(0), isNull);
    for (final t in mushafTints.skip(1)) {
      final m = duotoneMatrix(t.dark!, t.light!);
      double out(int row, double grey) => m[row * 5] * grey + m[row * 5 + 1] * grey + m[row * 5 + 2] * grey + m[row * 5 + 4];
      expect(out(0, .94 * 255), closeTo(t.light!.r * 255, .5)); // أرضية الورق ← الفاتح
      expect(out(2, .45 * 255), closeTo(t.dark!.b * 255, .5)); // الزخرفة ← الغامق
    }
  });

  test('التذكيرات: الورد اليومي، والكهف يوم الجمعة، والملك، والتحفيظ — مطفأة حتى يشغّلها المستخدم', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    expect(Adhan.reminders.map((r) => r.$1), ['wird', 'kahf', 'mulk', 'hifz']);
    expect(Adhan.reminders.firstWhere((r) => r.$1 == 'kahf').$4, isTrue);
    for (final r in Adhan.reminders) {
      expect(Adhan.remOn(p, r.$1), isFalse);
    }
    expect(Adhan.remMinute(p, 'wird'), 18 * 60);
    expect(Adhan.remMinute(p, 'kahf'), 11 * 60);
    await p.setInt('rem_mulk_min', 21 * 60 + 30);
    expect(Adhan.remMinute(p, 'mulk'), 21 * 60 + 30);
  });

  test('الواجهة: «لوّن مصحفك» في الإعدادات و«التحكم بالإشعارات» في صفحة الأذان', () {
    expect(File('lib/screens/settings.dart').readAsStringSync().contains('لوّن مصحفك'), isTrue);
    expect(File('lib/screens/adhan_adhkar.dart').readAsStringSync().contains('التحكم بالإشعارات'), isTrue);
    expect(File('lib/screens/mushaf_image.dart').readAsStringSync().contains('tintFilter(tint)'), isTrue);
  });
}
