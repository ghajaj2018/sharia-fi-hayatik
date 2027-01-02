import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('بلاغ المالك ٢ يناير ٢٠٢٧: الإطار الجانبي للمصحف لا يسودّ مع الخط السميك (حدّا أرضية النص لكل صفحة)', () {
    final d = jsonDecode(File('assets/mushaf/ayah_boxes.json').readAsStringSync()) as Map;
    for (var p = 3; p <= 604; p++) {
      final v = d['$p'] as Map;
      expect(v['tx'], isA<List>(), reason: 'صفحة $p');
      final tx = v['tx'] as List;
      expect((tx[0] as num) > .09 && (tx[1] as num) < .93, isTrue, reason: 'صفحة $p');
      expect((tx[1] as num) - (tx[0] as num) > .6, isTrue, reason: 'صفحة $p');
    }
    // صفحة ٥٦٤ (صورة المالك): أرضية النص تبدأ بعد الإطار
    expect(((d['564'] as Map)['tx'] as List)[0], greaterThan(.19));
    // شريط عنوان السورة لا يُثخَّن: صفحة ٥٦٤ سطر ٦، وصفحة ٥٥١ سطر ٧
    expect((d['564'] as Map)['hd'], 32);
    expect((d['551'] as Map)['hd'], 64);
    final s = File('lib/screens/mushaf_image.dart').readAsStringSync();
    expect(s.contains('_FracPathClip('), isTrue);
    // الصفحتان ١ و٢: التثخين داخل أسطر الكتابة وحدها
    expect(s.contains('boxes.textL == null ? boxes.rows : const []'), isTrue);
    // أمر المالك ٢ يناير ٦:٤١ ص: «في اي حاله» — دوائر أرقام الآيات لا تغمق في التمرير أيضاً
    expect(s.contains('for (final m in boxes.markers)'), isTrue);
    expect(s.contains('boxes.textL! + .008'), isTrue);
  });
}
