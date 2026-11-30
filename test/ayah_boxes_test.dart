import 'dart:io';
import 'dart:ui';
import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/ayah_boxes.dart';

/// بيانات حقيقية من صور الصفحات ١٨٤ و٢٠٨ و٦٠٤ بعد معالجتها بأدوات tools/.
void main() {
  final all = AyahBoxes.parse(File('test/fixtures/boxes_184.json').readAsStringSync());
  final p184 = all[184]!, p604 = all[604]!, p208 = all[208]!;

  test('تسع دوائر لتسع آيات (الأنفال ٥٣–٦١)', () => expect(p184.markers.length, 9));
  test('١٥ سطراً لكل صفحة', () => expect(p184.rows.length, 15));
  test('الآية ٥٣ تبدأ من أول سطر', () => expect(p184.rectsFor(0).first.top, p184.rows[0].top));
  test('الإخلاص ١ تبدأ بعد اسم السورة والبسملة (السطر ٢)', () => expect(p604.rectsFor(0).first.top, p604.rows[2].top));
  test('الفلق ١ تبدأ بعد اسم السورة والبسملة', () => expect(p604.rectsFor(4).first.top, p604.rows[p604.markers[3].$3 + 3].top));
  test('يونس ١: اسم السورة في الصفحة السابقة، فتبدأ بعد البسملة (السطر ١)', () => expect(p208.rectsFor(0).first.top, p208.rows[1].top));
  test('لمس الدائرة يختار آيتها', () {
    for (var k = 0; k < p184.markers.length; k++) {
      final m = p184.markers[k];
      expect(p184.hit(Offset(m.$1, (p184.rows[m.$3].top + p184.rows[m.$3].bottom) / 2)), k);
    }
  });
  test('اللمس يسار الدائرة يختار الآية التالية (القراءة من اليمين إلى اليسار)', () {
    for (var k = 0; k < p184.markers.length - 1; k++) {
      final m = p184.markers[k];
      if (p184.markers[k + 1].$4 != m.$3) continue;
      expect(p184.hit(Offset(m.$1 - p184.r * 1.5, (p184.rows[m.$3].top + p184.rows[m.$3].bottom) / 2)), k + 1);
    }
  });
}
