import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:sharia_fi_hayatik/logic/mushaf_spread.dart';

/// الإصدار ٢٩ — أمرا المالك (٨ ديسمبر):
/// (ط) صفحة مصحف المدينة ملء الشاشة، والأيقونات تظهر وتختفي، وقائمة للآية.
/// (ي) خط المصحف أسود سميك واضح، والأصل «سميك» مع خيار «عادي».
void main() {
  final all = MushafSpread.parse(ByteData.sublistView(File('assets/mushaf/spread.bin').readAsBytesSync()));

  test('بيانات التباعد لأغلب صفحات المصحف، والصفحتان ١ و٢ كما هما', () {
    expect(all.length, greaterThan(580));
    expect(all.containsKey(1), isFalse);
    expect(all.containsKey(2), isFalse);
    expect(all.containsKey(3), isTrue);
  });

  test('مسارات القصّ بين الأسطر لا تتقاطع وتبقى داخل أرضية النص', () {
    for (final sp in all.values) {
      expect(sp.cuts.length, 14);
      for (var k = 0; k < 14; k++) {
        for (var j = 0; j < sp.cuts[k].length; j++) {
          final y = sp.cuts[k][j];
          expect(y > sp.top && y < sp.bottom, isTrue);
          if (k > 0) expect(y > sp.cuts[k - 1][j], isTrue);
        }
      }
    }
  });

  test('اللمس بعد التباعد يرجع إلى موضعه الصحيح في الصفحة الأصلية', () {
    final sp = all[50]!;
    const g = 12.0;
    for (var i = 0; i < 15; i++) {
      final y = (sp.bounds[i] + sp.bounds[i + 1]) / 2; // وسط السطر i
      expect(sp.lineOf(y), i);
      final shown = y + sp.shift(y, g);
      expect(sp.unshift(shown, g), closeTo(y, .001));
    }
    // مع فراغ فوق النص وتحته (تباعد طبيعي)
    for (var i = 0; i < 15; i++) {
      final y = (sp.bounds[i] + sp.bounds[i + 1]) / 2;
      expect(sp.unshift(y + sp.shift(y, g, 30), g, 30), closeTo(y, .001));
    }
    expect(File('lib/screens/mushaf_image.dart').readAsStringSync().contains('/ 15 * .3'), isTrue);
    // الفراغ الجديد بين السطرين ليس آية: يُظهر الأزرار أو يخفيها
    expect(sp.unshift(sp.bounds[1] + g / 2, g), isNull);
  });

  test('عنوان السورة لا يُثخَّن (آل عمران: السطر الأول)', () {
    expect(all[50]!.isHeader(0), isTrue);
    expect(all[50]!.isHeader(3), isFalse);
  });

  test('الخط السميك هو الأصل، وفي الإعدادات «خط المصحف: عادي / سميك»', () {
    expect(File('lib/state.dart').readAsStringSync().contains("prefs.getBool('mushafBold') ?? true"), isTrue);
    final st = File('lib/screens/settings.dart').readAsStringSync();
    expect(st.contains('خط المصحف') && st.contains("'عادي'") && st.contains("'سميك'"), isTrue);
  });

  test('ملء الشاشة وقائمة الآية (التفسير، الاستماع، المفضلة، المشاركة)', () {
    final m = File('lib/screens/mushaf.dart').readAsStringSync();
    expect((m.contains('SystemUiMode.immersiveSticky') || m.contains('SystemBars.full()')) && m.contains('_setBars'), isTrue);
    expect(m.contains('_toggleBars') && m.contains('MushafSpreadPage'), isTrue);
    expect(m.contains('مشاركة الآية'), isTrue);
    expect(File('android_extra/kotlin/MainActivity.kt').readAsStringSync().contains('"shareText"'), isTrue);
  });
}
