import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

/// صفحات المصحف المصوّرة (طبعة المدينة الحديثة) هي المرجع: عدد علامات الآيات في صورة كل صفحة
/// يجب أن يساوي عدد آياتها في نص المصحف، وإلا عرض التطبيق النص المكتوب بدل صورة الصفحة.
void main() {
  test('كل صفحات المصحف الـ٦٠٤: عدد الآيات في النص = عدد العلامات في الصورة', () {
    final boxes = jsonDecode(File('assets/mushaf/ayah_boxes.json').readAsStringSync()) as Map<String, dynamic>;
    final quran = jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List;
    final count = <int, int>{};
    for (final a in quran) {
      final p = (a as List)[2] as int;
      count[p] = (count[p] ?? 0) + 1;
    }
    final bad = <String>[];
    for (var p = 1; p <= 604; p++) {
      final m = ((boxes['$p'] as Map)['markers'] as List).length;
      if (m != (count[p] ?? 0)) bad.add('صفحة $p: علامات $m، آيات ${count[p] ?? 0}');
    }
    expect(bad, isEmpty);
  });
  test('الأنعام ١٢٥–١٣٠ في الصفحة ١٤٤، و١٣١ في أول الصفحة ١٤٥', () {
    final quran = jsonDecode(File('assets/data/quran.json').readAsStringSync()) as List;
    int pageOf(int s, int a) => (quran.firstWhere((x) => x[0] == s && x[1] == a) as List)[2] as int;
    expect(pageOf(6, 125), 144);
    expect(pageOf(6, 130), 144);
    expect(pageOf(6, 131), 145);
    expect(pageOf(87, 11), 592); // الأعلى ١١ أول الصفحة ٥٩٢
  });
}
