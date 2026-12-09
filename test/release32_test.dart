import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/logic/adhan.dart';
import 'package:sharia_fi_hayatik/logic/mushaf_tint.dart';

/// الإصدار ٣٢ — أمر المالك (٩ ديسمبر): «لوّن مصحفك» بألوان صورته الستة، و«التحكم بالإشعارات».
void main() {
  test('ستة ألوان أولها الأزرق الأصلي، وتدوير اللون يُبقي الأبيض والأسود', () {
    expect(mushafTints.length, 6);
    expect(mushafTints.first.hue, 0);
    expect(tintFilter(0), isNull);
    for (final t in mushafTints) {
      final m = hueMatrix(t.hue);
      for (var r = 0; r < 3; r++) {
        expect(m[r * 5] + m[r * 5 + 1] + m[r * 5 + 2], closeTo(1, 1e-9)); // الأبيض يبقى أبيض
      }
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
