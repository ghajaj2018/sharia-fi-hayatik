import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sharia_fi_hayatik/data/repository.dart';
import 'package:sharia_fi_hayatik/logic/mushaf.dart';
import 'package:sharia_fi_hayatik/state.dart';

/// الإصدار ٣٣ — أمر المالك (٩ ديسمبر ١٠:٤٧ ص): كل ما يخص القرآن الكريم في قائمة واحدة داخل المصحف.
void main() {
  test('بنود القائمة بترتيب المالك', () {
    final m = File('lib/screens/quran_menu.dart').readAsStringSync();
    var at = 0;
    for (final w in ['القرآن (المصحف)', 'فهرس السور', 'الأجزاء', 'العلامة المرجعية', 'التحفيظ', 'القراء والتلاوات الصوتية', 'الختمة', 'القراءة الليلية', 'إخفاء الآيات وعودتها', 'عدم إطفاء الشاشة', 'المعاني', 'اتجاه المصحف', 'لون المصحف', 'التفاسير']) {
      final i = m.indexOf("'$w'", at);
      expect(i, greaterThan(at), reason: w);
      at = i;
    }
  });

  test('الأجزاء الثلاثون تبدأ من صفحاتها في مصحف المدينة', () {
    expect(juzStartPage.length, 30);
    expect(juzStartPage.first, 1);
    expect(juzStartPage[29], 582);
  });

  test('الختمة والإعدادات الجديدة', () async {
    SharedPreferences.setMockInitialValues({});
    final s = AppState(Repository(), await SharedPreferences.getInstance());
    expect(s.keepScreenOn, isTrue);
    expect(s.mushafNight, isFalse);
    expect(s.mushafHide, isFalse);
    expect(s.mushafOrientation, 0);
    s.markKhatmaPage(1);
    s.markKhatmaPage(2);
    s.markKhatmaPage(2);
    expect(s.khatmaPages, {1, 2});
    for (var p = 3; p <= 604; p++) {
      s.markKhatmaPage(p);
    }
    expect(s.khatmaDone, 1);
    expect(s.khatmaPages, isEmpty);
  });
}
