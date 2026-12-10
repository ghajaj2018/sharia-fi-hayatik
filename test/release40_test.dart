import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// الإصدار ٤٠ — أوامر المالك بعد تجربة الإصدار ٣٩.
void main() {
  test('تذييل «حول البرنامج» في أسفل الواجهة الرئيسية، وهو نفسه في الصفحات الداخلية', () {
    final home = File('lib/screens/home.dart').readAsStringSync();
    final w = File('lib/widgets.dart').readAsStringSync();
    expect(home.contains('const CreditFooter(),'), isTrue);
    expect(w.contains('class CreditFooter'), isTrue);
    expect("const CreditFooter(),".allMatches(w).length, 1); // AppPage يستعمل التذييل نفسه
    final l = File('lib/l10n.dart').readAsStringSync();
    for (final x in ['وافهم، واعمل', 'وقفٌ لله تعالى وصدقة جارية', 'حول البرنامج', 'تحت إشراف الشيخ وحيد بالي', 'تصميم المبرمج جمال حجاج', '© جميع الحقوق محفوظة']) {
      expect(l.contains(x), isTrue, reason: x);
    }
  });

  test('أيقونات الرئيسية كلٌّ في موضعه، وما فوق «الصلاة» كما هو', () {
    final h = File('lib/screens/home.dart').readAsStringSync();
    int at(String x) {
      final i = h.indexOf(x);
      expect(i >= 0, isTrue, reason: x);
      return i;
    }

    // الأقسام الأربعة والبحث الذكي أولاً كما هي
    expect(at("'القرآن الكريم'") < at('const _SmartCard()'), isTrue);
    expect(at('const _SmartCard()') < at("'الصلاة'"), isTrue);
    // الصلاة: الأذان، المواقيت، القبلة، المساجد القريبة
    expect(at("'الصلاة'") < at("'المساجد القريبة'") && at("'المساجد القريبة'") < at("'الذكر والتعلّم'"), isTrue);
    // الذكر والتعلّم: الأذكار، المسبحة، تعلّم، الحج والعمرة
    expect(at("'الذكر والتعلّم'") < at("'الحج والعمرة'") && at("'الحج والعمرة'") < at("'أدوات'"), isTrue);
    // أدوات: التقويم، الزكاة، اكتب سؤالك، الإعدادات — ثم مكتبتي
    expect(at("'أدوات'") < at("s.t('q_hijri')") && at("'حاسبة الزكاة'") < at("'مكتبتي'") && at("'الإعدادات'") < at("'مكتبتي'"), isTrue);
    expect(h.contains("'الذكر والدعاء'"), isFalse);
  });
}
