import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٤١ — أوامر الشيخ وحيد بعد تجربة الإصدار ٤٠.
void main() {
  test('عدّاد الذكر يطابق العدد المكتوب في نصه («حسبي الله» سبع مرات)', () {
    final all = jsonDecode(File('assets/data/adhkar.json').readAsStringSync()) as List;
    int count(int cat, int id) => ((all.firstWhere((c) => c['id'] == cat)['array'] as List).firstWhere((x) => x['id'] == id)['count'] as num).toInt();
    expect(count(1, 9), 7); // حسبي الله لا إله إلا هو… (سبع مرات)
    expect(count(49, 2), 7); // أسأل الله العظيم رب العرش العظيم أن يشفيك (سبع مرات)
    expect(count(37, 2), 3); // من خاف ظلم السلطان (ثلاث مرات)
    expect(count(31, 1), 3); // من رأى الرؤيا (ثلاث مرات)
    // الإصدار ٤٢: مراجعة المالك لكل الأعداد
    expect(count(33, 1), 3); // سبحان الملك القدوس بعد الوتر ثلاث مرات
    expect(count(18, 5), 3); // الاستفتاح: الله أكبر كبيراً… ثلاثاً
    expect(count(27, 1), 3); // أستغفر الله (ثلاثاً) بعد السلام
    expect(count(27, 2), 3); // لا إله إلا الله… قدير [ثلاثاً]
    expect(count(2, 8), 100); // تسبيح النوم ٣٣+٣٣+٣٤
    expect(count(84, 1), 100); // رب اغفر لي وتب علي… مائة مرة في المجلس
    expect(count(1, 1), 1); // ما لا عدد له يبقى مرة واحدة

    // فحص عام: كل ذكر مختوم بـ«(… مرات)» عدّاده يطابقه
    const words = {'ثلاث': 3, 'سبع': 7, 'عشر': 10, 'مائة': 100, 'مئة': 100};
    final strip = RegExp('[ً-ْٰـ]');
    for (final c in all) {
      for (final x in c['array'] as List) {
        final t = (x['text'] as String).replaceAll(strip, '').trim();
        final m = RegExp(r'\((\S+) مر[اّ]?ت\)\.?$').firstMatch(t);
        if (m == null || !words.containsKey(m[1])) continue;
        expect(x['count'], words[m[1]], reason: '${c['category']} / ${x['id']}');
      }
    }
  });
}
