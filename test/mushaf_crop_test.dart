import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/ayah_boxes.dart';

/// أمر الشيخ وحيد بالي: تكبير صفحة المصحف لتملأ المساحة البيضاء، والصورة نفسها لا تُمسّ.
void main() {
  final all = AyahBoxes.parse(File('assets/mushaf/ayah_boxes.json').readAsStringSync());

  test('لكل صفحات المصحف الـ٦٠٤ إطار يُعرض مكبّراً', () {
    expect(all.length, 604);
    for (final e in all.entries) {
      final c = e.value.crop;
      expect(c.left >= 0 && c.top >= 0 && c.right <= 1 && c.bottom <= 1, isTrue, reason: 'صفحة ${e.key}');
      expect(c.width > .7 && c.width < 1, isTrue, reason: 'صفحة ${e.key}: ${c.width}');
      expect(c.height > .8 && c.height < 1, isTrue, reason: 'صفحة ${e.key}: ${c.height}');
    }
  });

  test('الإطار يحوي كل أسطر الصفحة ودوائر الآيات فلا يُقصّ شيء من النص', () {
    for (final e in all.entries) {
      final b = e.value, c = b.crop;
      for (final r in b.rows) {
        expect(c.left <= r.left + .001 && r.right <= c.right + .001 && c.top <= r.top + .001 && r.bottom <= c.bottom + .001, isTrue, reason: 'صفحة ${e.key}');
      }
    }
  });

  test('اللمس على الصفحة المكبّرة يصيب الآية نفسها', () {
    final b = all[3]!;
    expect(b.shownAspect, greaterThan(b.aspect * .9));
    final m = b.markers.first;
    final shown = Offset((m.$1 - b.crop.left) / b.crop.width, (m.$2 - b.crop.top) / b.crop.height);
    final back = b.toPage(shown);
    expect((back.dx - m.$1).abs() < 1e-9 && (back.dy - m.$2).abs() < 1e-9, isTrue);
  });

  test('الصورة نفسها لم تتغيّر: لا يُكتب في ملفات الصفحات شيء', () {
    final src = File('tools/mushaf_crop.py').readAsStringSync();
    expect(src.contains('.save('), isFalse);
    expect(jsonDecode(File('assets/mushaf/ayah_boxes.json').readAsStringSync())['3']['crop'], isA<List>());
  });
}
